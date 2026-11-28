import 'package:semob_etl_api/src/dominio/linha_rejeitada.dart';
import 'package:semob_etl_api/src/aplicacao/resultado_ingestao.dart';
import 'package:semob_etl_api/src/dominio/tipo_relatorio.dart';
import 'package:test/test.dart';

void main() {
  group('ResultadoIngestao', () {
    const rejeitada = LinhaRejeitada(primeiraCelula: 'x', motivo: 'm');

    test('soma os documentos gerados de todas as tabelas', () {
      final resultado = ResultadoIngestao(
        nomeArquivo: 'a.html',
        tabelas: const [
          ResultadoDaTabela(
            tipo: TipoRelatorio.fcv,
            linhasLidas: 32,
            documentosGerados: 31,
          ),
          ResultadoDaTabela(
            tipo: TipoRelatorio.passageiros,
            linhasLidas: 32,
            documentosGerados: 31,
          ),
        ],
      );

      expect(resultado.documentosGerados, 62);
      expect(resultado.temRejeicoes, isFalse);
    });

    test('reúne as linhas rejeitadas de todas as tabelas', () {
      final resultado = ResultadoIngestao(
        nomeArquivo: 'a.html',
        tabelas: const [
          ResultadoDaTabela(
            tipo: TipoRelatorio.fcv,
            linhasLidas: 3,
            documentosGerados: 2,
            linhasRejeitadas: [rejeitada],
          ),
        ],
      );

      expect(resultado.linhasRejeitadas, [rejeitada]);
      expect(resultado.temRejeicoes, isTrue);
    });

    test('documentosGravados negativo é um erro de programação', () {
      expect(
        () => ResultadoIngestao(
          nomeArquivo: 'a.html',
          tabelas: const [],
          documentosGravados: -1,
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
