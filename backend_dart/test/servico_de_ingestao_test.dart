import 'package:semob_etl_api/src/aplicacao/servico_de_ingestao.dart';
import 'package:semob_etl_api/src/dominio/documento_para_gravar.dart';
import 'package:semob_etl_api/src/dominio/leitor_de_relatorio.dart';
import 'package:semob_etl_api/src/dominio/relatorio_invalido_exception.dart';
import 'package:semob_etl_api/src/dominio/repositorio_de_documentos.dart';
import 'package:semob_etl_api/src/dominio/tabela_bruta.dart';
import 'package:semob_etl_api/src/dominio/tipo_relatorio.dart';
import 'package:semob_etl_api/src/dominio/transformador_de_tabela.dart';
import 'package:test/test.dart';

/// Leitor falso: devolve as tabelas combinadas, ou lança o erro combinado.
class _LeitorFalso implements LeitorDeRelatorio {
  _LeitorFalso({this.tabelas = const [], this.erro});

  final List<TabelaBruta> tabelas;
  final RelatorioInvalidoException? erro;

  @override
  List<TabelaBruta> ler(List<int> bytes) {
    if (erro != null) throw erro!;
    return tabelas;
  }
}

/// Repositório falso: guarda cada chamada recebida.
class _RepositorioFalso implements RepositorioDeDocumentos {
  final chamadas = <List<DocumentoParaGravar>>[];
  final origens = <String>[];

  @override
  Future<int> gravar(
    List<DocumentoParaGravar> documentos, {
    required String arquivoOrigem,
  }) async {
    chamadas.add(documentos);
    origens.add(arquivoOrigem);
    return documentos.length;
  }
}

const _cabecalhosFcv = [
  'Data', 'manha_p', 'manha_r', 'tarde_p', 'tarde_r', 'noite_p',
  'noite_r', 'programadas', 'realizadas',
];
const _cabecalhosResumoGeral = [
  'Data', 'diaSem', 'nrVeiculos', 'nrMaxVeicFx', 'nrViagensProgr',
  'nrViagensRealiz', 'Dif Viagens', 'kmProd', 'kmImprod', 'kmTotal',
];
const _cabecalhosResumoLinhas = ['Data', 'Linha', 'kmTotal', 'nrViagens'];

TabelaBruta _tabelaFcv() => TabelaBruta(
      cabecalhos: _cabecalhosFcv,
      linhas: const [
        ['01/08/2026', '372', '370', '303', '303', '249', '249', '924', '922'],
      ],
    );

TabelaBruta _tabelaResumoGeral({required int invalidas}) => TabelaBruta(
      cabecalhos: _cabecalhosResumoGeral,
      linhas: [
        for (var dia = 1; dia <= 10; dia++)
          [
            '${dia.toString().padLeft(2, '0')}/08/2026',
            'SAB', '50', '30', '900', '880', '20',
            dia <= invalidas ? 'abc' : '1.803,2',
            '200,5', '2.003,7',
          ],
      ],
    );

TabelaBruta _tabelaResumoLinhas() => TabelaBruta(
      cabecalhos: _cabecalhosResumoLinhas,
      linhas: const [
        ['01/08/2026', '1', '120,5', '30'],
        ['01/08/2026', '2', '80,0', '20'],
      ],
    );

TabelaBruta _tabelaSaldos() => TabelaBruta(
      cabecalhos: const ['Série', 'Saldo Final'],
      linhas: const [
        ['123', '10,00'],
      ],
    );

void main() {
  late _RepositorioFalso repositorio;

  ServicoDeIngestao servicoCom(LeitorDeRelatorio leitor) => ServicoDeIngestao(
        leitor: leitor,
        transformador: const TransformadorDeTabela(),
        repositorio: repositorio,
      );

  setUp(() => repositorio = _RepositorioFalso());

  test('grava os documentos gerados e informa quantos foram gravados', () async {
    final servico = servicoCom(_LeitorFalso(tabelas: [_tabelaFcv()]));

    final resultado = await servico.ingerir(
      nomeArquivo: 'Mensal_FCV_202608.html',
      conteudo: const [],
    );

    expect(repositorio.chamadas.single.single.id, '2026-08-01');
    expect(repositorio.origens.single, 'Mensal_FCV_202608.html');
    expect(resultado.nomeArquivo, 'Mensal_FCV_202608.html');
    expect(resultado.tabelas.single.tipo, TipoRelatorio.fcv);
    expect(resultado.tabelas.single.linhasLidas, 1);
    expect(resultado.documentosGerados, 1);
    expect(resultado.documentosGravados, 1);
  });

  test('várias tabelas do mesmo arquivo vão ao repositório numa só chamada',
      () async {
    final servico = servicoCom(
      _LeitorFalso(tabelas: [_tabelaResumoLinhas(), _tabelaFcv()]),
    );

    final resultado = await servico.ingerir(
      nomeArquivo: 'relatorio.html',
      conteudo: const [],
    );

    expect(repositorio.chamadas, hasLength(1));
    expect(repositorio.chamadas.single, hasLength(3));
    expect(resultado.tabelas.map((t) => t.tipo), [
      TipoRelatorio.resumoLinhas,
      TipoRelatorio.fcv,
    ]);
    expect(resultado.documentosGravados, 3);
  });

  test('tabela de tipo sem transformação gera aviso e não grava nada', () async {
    final servico = servicoCom(_LeitorFalso(tabelas: [_tabelaSaldos()]));

    final resultado = await servico.ingerir(
      nomeArquivo: 'Saldos_Mensal.html',
      conteudo: const [],
    );

    final tabela = resultado.tabelas.single;
    expect(tabela.tipo, TipoRelatorio.saldoCartoes);
    expect(tabela.documentosGerados, 0);
    expect(tabela.aviso, contains('SALDO_CARTOES'));
    expect(repositorio.chamadas, isEmpty);
    expect(resultado.documentosGravados, 0);
  });

  test('linhas rejeitadas são reportadas e o restante é gravado', () async {
    final servico = servicoCom(
      _LeitorFalso(tabelas: [_tabelaResumoGeral(invalidas: 1)]),
    );

    final resultado = await servico.ingerir(
      nomeArquivo: 'resumo.html',
      conteudo: const [],
    );

    expect(resultado.temRejeicoes, isTrue);
    expect(resultado.linhasRejeitadas.single.primeiraCelula, '01/08/2026');
    expect(resultado.documentosGravados, 9);
  });

  test('uma tabela inválida recusa o arquivo inteiro sem gravar nada', () async {
    final servico = servicoCom(
      _LeitorFalso(
        tabelas: [_tabelaFcv(), _tabelaResumoGeral(invalidas: 4)],
      ),
    );

    await expectLater(
      servico.ingerir(nomeArquivo: 'arquivo.html', conteudo: const []),
      throwsA(
        isA<RelatorioInvalidoException>().having(
          (e) => e.codigo,
          'codigo',
          CodigoErroRelatorio.inconsistenciasAcimaDoLimite,
        ),
      ),
    );
    expect(repositorio.chamadas, isEmpty);
  });

  test('erro do leitor sobe sem gravar nada', () async {
    final servico = servicoCom(
      _LeitorFalso(
        erro: const RelatorioInvalidoException(
          CodigoErroRelatorio.semTabelaDeDados,
          'sem tabelas',
        ),
      ),
    );

    await expectLater(
      servico.ingerir(nomeArquivo: 'vazio.html', conteudo: const []),
      throwsA(isA<RelatorioInvalidoException>()),
    );
    expect(repositorio.chamadas, isEmpty);
  });
}
