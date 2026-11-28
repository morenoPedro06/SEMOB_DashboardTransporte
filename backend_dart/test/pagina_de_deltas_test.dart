import 'package:semob_etl_api/src/dominio/pagina_de_deltas.dart';
import 'package:test/test.dart';

Map<String, Object?> _doc(String id, int epoch) => {
      '_id': id,
      'metadados': {'sync_epoch_ms': epoch},
    };

void main() {
  group('PaginaDeDeltas.montar', () {
    test('sem documentos, o cursor não anda', () {
      final pagina = PaginaDeDeltas.montar(
        desdeEpochMs: 1000,
        consolidadoDiario: const [],
        operacaoLinhas: const [],
      );

      expect(pagina.ultimoEpochMs, 1000);
      expect(pagina.temAtualizacoes, isFalse);
      expect(pagina.temMais, isFalse);
    });

    test('sem página cheia, o cursor vai ao maior instante entregue', () {
      final pagina = PaginaDeDeltas.montar(
        desdeEpochMs: 1000,
        consolidadoDiario: [_doc('a', 1500)],
        operacaoLinhas: [_doc('b', 1800), _doc('c', 1200)],
      );

      expect(pagina.ultimoEpochMs, 1800);
      expect(pagina.temAtualizacoes, isTrue);
      expect(pagina.temMais, isFalse);
    });

    test('com página cheia, o cursor para no menor teto para não perder dados',
        () {
      final pagina = PaginaDeDeltas.montar(
        desdeEpochMs: 1000,
        consolidadoDiario: [_doc('a', 1500), _doc('b', 2000)],
        operacaoLinhas: [_doc('c', 1200)],
        tetosDeCursor: [2000, 1200],
      );

      expect(pagina.ultimoEpochMs, 1200);
      expect(pagina.temMais, isTrue);
    });

    test('documento sem metadados não move o cursor', () {
      final pagina = PaginaDeDeltas.montar(
        desdeEpochMs: 1000,
        consolidadoDiario: [
          {'_id': 'a'},
        ],
        operacaoLinhas: const [],
      );

      expect(pagina.ultimoEpochMs, 1000);
      expect(pagina.temAtualizacoes, isTrue);
    });
  });
}
