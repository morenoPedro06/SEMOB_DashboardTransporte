import 'package:semob_etl_api/src/dominio/relatorio_invalido_exception.dart';
import 'package:test/test.dart';

import '../apoio/api_de_teste.dart';

const _arquivo = (
  campo: 'files',
  arquivo: 'Mensal_FCV_202608.html',
  conteudo: '<html></html>',
);

void main() {
  late RepositorioFalso repositorio;

  setUp(() => repositorio = RepositorioFalso());

  group('POST /api/v1/admin/ingest', () {
    test('ingere o arquivo e resume o que foi aproveitado', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(pedidoMultipart([_arquivo]));

      expect(resposta.statusCode, 200);
      expect(await corpoJson(resposta), [
        {
          'nome_arquivo': 'Mensal_FCV_202608.html',
          'documentos_gerados': 1,
          'documentos_gravados': 1,
          'tem_rejeicoes': false,
          'tabelas': [
            {
              'tipo': 'FCV',
              'linhas_lidas': 1,
              'documentos_gerados': 1,
              'aviso': null,
              'linhas_rejeitadas': <Object?>[],
            },
          ],
        },
      ]);
      expect(repositorio.chamadas, hasLength(1));
    });

    test('processa vários arquivos na ordem em que chegaram', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(
        pedidoMultipart([
          _arquivo,
          (campo: 'files', arquivo: 'outro.html', conteudo: '<html></html>'),
        ]),
      );

      final corpo = (await corpoJson(resposta))! as List<Object?>;
      expect(
        corpo.map((r) => (r! as Map<String, Object?>)['nome_arquivo']),
        ['Mensal_FCV_202608.html', 'outro.html'],
      );
    });

    test('ignora campos que não são o arquivo', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(
        pedidoMultipart([
          (campo: 'observacao', arquivo: null, conteudo: 'texto livre'),
          _arquivo,
        ]),
      );

      expect(resposta.statusCode, 200);
      expect(repositorio.chamadas, hasLength(1));
    });

    test('sem arquivos responde 422 INGEST_NO_FILES', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(
        pedidoMultipart([
          (campo: 'observacao', arquivo: null, conteudo: 'texto livre'),
        ]),
      );

      expect(resposta.statusCode, 422);
      expect((await detalheDoErro(resposta))['code'], 'INGEST_NO_FILES');
    });

    test('corpo que não é multipart responde 400', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(
        pedidoMultipart(const []).change(
          headers: {'content-type': 'application/json'},
        ),
      );

      expect(resposta.statusCode, 400);
      expect((await detalheDoErro(resposta))['code'], 'INGEST_INVALID_FILE');
    });

    test('sem Content-Length responde 411', () async {
      final api = montarApiDeTeste(repositorio: repositorio);

      final resposta = await api(
        pedidoMultipart([_arquivo], semContentLength: true),
      );

      expect(resposta.statusCode, 411);
      expect(
        (await detalheDoErro(resposta))['code'],
        'INGEST_LENGTH_REQUIRED',
      );
    });

    test('envio maior que o limite responde 413 antes de ler o corpo', () async {
      final api = montarApiDeTeste(
        repositorio: repositorio,
        configuracao: configuracaoDeTeste(limiteDeBytes: 100),
      );

      final resposta = await api(
        pedidoMultipart([_arquivo], contentLength: 1000),
      );

      expect(resposta.statusCode, 413);
      expect((await detalheDoErro(resposta))['code'], 'INGEST_TOO_LARGE');
      expect(repositorio.chamadas, isEmpty);
    });

    test('arquivos demais respondem 400 e nada é gravado', () async {
      final api = montarApiDeTeste(
        repositorio: repositorio,
        configuracao: configuracaoDeTeste(limiteDeArquivos: 3),
      );

      final resposta = await api(
        pedidoMultipart([for (var i = 0; i < 4; i++) _arquivo]),
      );

      expect(resposta.statusCode, 400);
      expect((await detalheDoErro(resposta))['code'], 'INGEST_INVALID_FILE');
      expect(repositorio.chamadas, isEmpty);
    });

    test('arquivo inválido responde 400 com o nome e o motivo em português',
        () async {
      final api = montarApiDeTeste(
        repositorio: repositorio,
        leitor: LeitorFalso(
          erro: const RelatorioInvalidoException(
            CodigoErroRelatorio.semTabelaDeDados,
            'detalhe técnico',
          ),
        ),
      );

      final resposta = await api(pedidoMultipart([_arquivo]));

      expect(resposta.statusCode, 400);
      final detalhe = await detalheDoErro(resposta);
      expect(detalhe['code'], 'INGEST_INVALID_FILE');
      expect(
        detalhe['message'],
        allOf(
          contains('Mensal_FCV_202608.html'),
          contains('não contém nenhuma tabela de dados'),
          isNot(contains('detalhe técnico')),
        ),
      );
      expect(repositorio.chamadas, isEmpty);
    });

    test('falha inesperada responde 500 sem vazar detalhes e vai para o log',
        () async {
      final erros = <Object>[];
      final api = montarApiDeTeste(
        repositorio: repositorio,
        leitor: LeitorFalso(erro: StateError('segredo interno')),
        erros: erros,
      );

      final resposta = await api(pedidoMultipart([_arquivo]));

      expect(resposta.statusCode, 500);
      final detalhe = await detalheDoErro(resposta);
      expect(detalhe['code'], 'INTERNAL_ERROR');
      expect(detalhe['message'], isNot(contains('segredo')));
      expect(erros.single, isA<StateError>());
    });
  });
}
