import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:semob_etl_api/src/dominio/pagina_de_deltas.dart';
import 'package:semob_etl_api/src/infraestrutura/normalizador_bson.dart';
import 'package:test/test.dart';

void main() {
  group('normalizarBson', () {
    test('Int64 vira int', () {
      final resultado = normalizarBson(Int64(1795780800000));

      expect(resultado, isA<int>());
      expect(resultado, 1795780800000);
    });

    test('percorre mapas e listas aninhados', () {
      final resultado = normalizarBson({
        '_id': 'a',
        'metadados': {'sync_epoch_ms': Int64(1795780800000), 'versao': 2},
        'faixas': [
          {'hora': 4, 'total': Int64(7)},
        ],
      });

      expect(resultado, {
        '_id': 'a',
        'metadados': {'sync_epoch_ms': 1795780800000, 'versao': 2},
        'faixas': [
          {'hora': 4, 'total': 7},
        ],
      });
    });

    test('outros valores passam sem mudança', () {
      expect(normalizarBson('texto'), 'texto');
      expect(normalizarBson(1.5), 1.5);
      expect(normalizarBson(null), isNull);
    });

    test('o resultado pode ser serializado em JSON', () {
      final resultado = normalizarBson({'epoch': Int64(1795780800000)});

      expect(jsonEncode(resultado), '{"epoch":1795780800000}');
    });

    test('o cursor lê o instante de um documento vindo do driver', () {
      final documento = normalizarBson({
        'metadados': {'sync_epoch_ms': Int64(1795780800000)},
      })! as Map<String, Object?>;

      expect(PaginaDeDeltas.epochDe(documento, 0), 1795780800000);
    });
  });
}
