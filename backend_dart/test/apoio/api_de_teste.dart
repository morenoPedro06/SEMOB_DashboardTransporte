import 'dart:convert';

import 'package:semob_etl_api/src/aplicacao/servico_de_ingestao.dart';
import 'package:semob_etl_api/src/aplicacao/token_de_sessao.dart';
import 'package:semob_etl_api/src/apresentacao/api.dart';
import 'package:semob_etl_api/src/apresentacao/configuracao.dart';
import 'package:semob_etl_api/src/dominio/consulta_de_deltas.dart';
import 'package:semob_etl_api/src/dominio/documento_para_gravar.dart';
import 'package:semob_etl_api/src/dominio/leitor_de_relatorio.dart';
import 'package:semob_etl_api/src/dominio/pagina_de_deltas.dart';
import 'package:semob_etl_api/src/dominio/repositorio_de_documentos.dart';
import 'package:semob_etl_api/src/dominio/tabela_bruta.dart';
import 'package:semob_etl_api/src/dominio/transformador_de_tabela.dart';
import 'package:shelf/shelf.dart';

import 'autenticacao_de_teste.dart';

/// Leitor falso: devolve as tabelas combinadas ou lança o erro combinado.
class LeitorFalso implements LeitorDeRelatorio {
  LeitorFalso({this.tabelas = const [], this.erro});

  final List<TabelaBruta> tabelas;
  final Object? erro;

  @override
  List<TabelaBruta> ler(List<int> bytes) {
    if (erro != null) throw erro!;
    return tabelas;
  }
}

/// Repositório falso: guarda cada chamada recebida.
class RepositorioFalso implements RepositorioDeDocumentos {
  final chamadas = <List<DocumentoParaGravar>>[];

  @override
  Future<int> gravar(
    List<DocumentoParaGravar> documentos, {
    required String arquivoOrigem,
  }) async {
    chamadas.add(documentos);
    return documentos.length;
  }
}

/// Consulta falsa: registra os argumentos e devolve os documentos combinados.
class ConsultaFalsa implements ConsultaDeDeltas {
  ConsultaFalsa({this.consolidado = const []});

  final List<Map<String, Object?>> consolidado;
  final chamadas = <({int desde, int limite})>[];

  @override
  Future<PaginaDeDeltas> consultarDeltas(
    int desdeEpochMs, {
    int limite = 500,
  }) async {
    chamadas.add((desde: desdeEpochMs, limite: limite));
    return PaginaDeDeltas.montar(
      desdeEpochMs: desdeEpochMs,
      consolidadoDiario: consolidado,
      operacaoLinhas: const [],
    );
  }
}

Configuracao configuracaoDeTeste({
  int limiteDeBytes = 1024 * 1024,
  int limiteDeArquivos = 3,
  List<String> origensPermitidas = const [],
}) =>
    Configuracao(
      uriDoMongo: 'mongodb://nao-usado',
      host: 'localhost',
      porta: 0,
      origensPermitidas: origensPermitidas,
      limiteDeBytes: limiteDeBytes,
      limiteDeArquivos: limiteDeArquivos,
    );

TabelaBruta tabelaFcv() => TabelaBruta(
      cabecalhos: const [
        'Data', 'manha_p', 'manha_r', 'tarde_p', 'tarde_r', 'noite_p',
        'noite_r', 'programadas', 'realizadas',
      ],
      linhas: const [
        ['01/08/2026', '372', '370', '303', '303', '249', '249', '924', '922'],
      ],
    );

/// API completa montada com dependências falsas.
Handler montarApiDeTeste({
  ConsultaDeDeltas? consulta,
  LeitorDeRelatorio? leitor,
  RepositorioFalso? repositorio,
  Configuracao? configuracao,
  List<Object>? erros,
  CenarioDeLogin? login,
  bool semLogin = false,
}) {
  final repo = repositorio ?? RepositorioFalso();
  return montarApi(
    consulta: consulta ?? ConsultaFalsa(),
    servico: ServicoDeIngestao(
      leitor: leitor ?? LeitorFalso(tabelas: [tabelaFcv()]),
      transformador: const TransformadorDeTabela(),
      repositorio: repo,
    ),
    configuracao: configuracao ?? configuracaoDeTeste(),
    autenticacao: semLogin ? null : (login ?? cenarioDeLogin()).servico,
    registrarErro: (erro, pilha) => erros?.add(erro),
  );
}

Request pedidoGet(String caminho, {Map<String, String> cabecalhos = const {}}) =>
    Request('GET', Uri.parse('http://localhost$caminho'), headers: cabecalhos);

/// Sessão válida no cenário padrão (mesmo segredo, relógio e e-mail).
final tokenPadraoDeTeste = TokenDeSessao(segredo: 'segredo-de-teste')
    .emitir(emailAutorizado, RelogioFalso().agora);

typedef ParteDeFormulario = ({String campo, String? arquivo, String conteudo});

/// Pedido `multipart/form-data` montado à mão.
///
/// [contentLength] sobrescreve o cabeçalho; `semContentLength` envia o corpo
/// como fluxo, que não declara tamanho. Por padrão vai logado; [semToken]
/// tira o cabeçalho `Authorization`.
Request pedidoMultipart(
  List<ParteDeFormulario> partes, {
  int? contentLength,
  bool semContentLength = false,
  String? token,
  bool semToken = false,
}) {
  const fronteira = 'FRONTEIRA-DE-TESTE';
  final corpo = StringBuffer();
  for (final parte in partes) {
    final arquivo =
        parte.arquivo == null ? '' : '; filename="${parte.arquivo}"';
    corpo
      ..write('--$fronteira\r\n')
      ..write('Content-Disposition: form-data; name="${parte.campo}"$arquivo\r\n')
      ..write('\r\n')
      ..write('${parte.conteudo}\r\n');
  }
  corpo.write('--$fronteira--\r\n');
  final bytes = utf8.encode(corpo.toString());

  return Request(
    'POST',
    Uri.parse('http://localhost/api/v1/admin/ingest'),
    body: semContentLength ? Stream.value(bytes) : bytes,
    headers: {
      'content-type': 'multipart/form-data; boundary=$fronteira',
      if (!semContentLength) 'content-length': '${contentLength ?? bytes.length}',
      if (!semToken) 'authorization': 'Bearer ${token ?? tokenPadraoDeTeste}',
    },
  );
}

Future<Object?> corpoJson(Response resposta) async =>
    jsonDecode(await resposta.readAsString());

/// O objeto `detail` do formato de erro da API.
Future<Map<String, Object?>> detalheDoErro(Response resposta) async {
  final corpo = (await corpoJson(resposta))! as Map<String, Object?>;
  return corpo['detail']! as Map<String, Object?>;
}
