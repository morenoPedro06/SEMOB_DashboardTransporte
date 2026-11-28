import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:semob_etl_api/src/aplicacao/servico_de_autenticacao.dart';
import 'package:semob_etl_api/src/aplicacao/servico_de_ingestao.dart';
import 'package:semob_etl_api/src/aplicacao/token_de_sessao.dart';
import 'package:semob_etl_api/src/apresentacao/api.dart';
import 'package:semob_etl_api/src/apresentacao/configuracao.dart';
import 'package:semob_etl_api/src/dominio/transformador_de_tabela.dart';
import 'package:semob_etl_api/src/infraestrutura/codigos_pendentes_em_memoria.dart';
import 'package:semob_etl_api/src/infraestrutura/enviador_sendgrid.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_de_arquivo_env.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_html_smart_report.dart';
import 'package:semob_etl_api/src/infraestrutura/limitador_em_memoria.dart';
import 'package:semob_etl_api/src/infraestrutura/lista_de_autorizados_criptografada.dart';
import 'package:semob_etl_api/src/infraestrutura/repositorio_mongo.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

/// Raiz de composição: o único lugar que conhece todas as implementações.
Future<void> main() async {
  // O ambiente do sistema vence o arquivo `.env` (produção não precisa dele).
  final ambiente = {
    ...lerArquivoEnv(Platform.environment['ENV_FILE'] ?? '.env'),
    ...Platform.environment,
  };
  final configuracao = Configuracao.doAmbiente(ambiente);
  void registrarErro(Object erro, StackTrace pilha) =>
      stderr.writeln('Falha não esperada: $erro\n$pilha');

  final repositorio = await RepositorioMongo.conectar(configuracao.uriDoMongo);
  await repositorio.garantirIndices();

  final servico = ServicoDeIngestao(
    leitor: LeitorHtmlSmartReport(),
    transformador: const TransformadorDeTabela(),
    repositorio: repositorio,
  );

  final api = montarApi(
    consulta: repositorio,
    servico: servico,
    configuracao: configuracao,
    autenticacao: _montarAutenticacao(configuracao.login, registrarErro),
    registrarErro: registrarErro,
  );
  final servidor = await shelf_io.serve(
    api,
    configuracao.host,
    configuracao.porta,
  );
  stdout.writeln(
    'SEMOB ETL API em http://${servidor.address.host}:${servidor.port}',
  );

  ProcessSignal.sigint.watch().listen((_) async {
    await servidor.close();
    await repositorio.fechar();
    exit(0);
  });
}

/// Se algo do login faltar ou falhar, a API sobe sem ele (503), como a
/// versão em Python: sincronização continua funcionando.
ServicoDeAutenticacao? _montarAutenticacao(
  ConfiguracaoDeLogin? login,
  void Function(Object erro, StackTrace pilha) registrarErro,
) {
  if (login == null) {
    stderr.writeln('Login desligado: variáveis de ambiente incompletas.');
    return null;
  }
  try {
    const janela = Duration(minutes: 10);
    return ServicoDeAutenticacao(
      autorizados: ListaDeAutorizadosCriptografada.carregar(
        caminho: login.caminhoDaAllowlist,
        chave: login.chaveDaAllowlist,
      ),
      enviador: EnviadorSendGrid(
        cliente: http.Client(),
        chaveDeApi: login.chaveDoSendGrid,
        remetente: login.remetente,
      ),
      pendentes: CodigosPendentesEmMemoria(),
      limites: LimitesDeLogin(
        pedidoPorEmail: LimitadorEmMemoria(maximo: 3, janela: janela),
        pedidoPorIp: LimitadorEmMemoria(maximo: 10, janela: janela),
        falhaPorEmail: LimitadorEmMemoria(maximo: 5, janela: janela),
        falhaPorIp: LimitadorEmMemoria(maximo: 20, janela: janela),
      ),
      sessao: TokenDeSessao(segredo: login.segredoDeSessao),
      registrarErro: registrarErro,
    );
  } on Object catch (erro) {
    stderr.writeln('Login desligado: não foi possível carregar a lista ($erro).');
    return null;
  }
}
