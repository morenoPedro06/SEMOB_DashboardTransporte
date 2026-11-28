import 'package:test/test.dart';

import '../apoio/api_de_teste.dart';

void main() {
  group('GET /api/v1/sync/deltas', () {
    test('sem parâmetros usa cursor 0 e página de 500', () async {
      final consulta = ConsultaFalsa();
      final api = montarApiDeTeste(consulta: consulta);

      final resposta = await api(pedidoGet('/api/v1/sync/deltas'));

      expect(resposta.statusCode, 200);
      expect(resposta.headers['content-type'], contains('application/json'));
      expect(consulta.chamadas.single, (desde: 0, limite: 500));
    });

    test('repassa o cursor e o limite pedidos', () async {
      final consulta = ConsultaFalsa();
      final api = montarApiDeTeste(consulta: consulta);

      await api(pedidoGet('/api/v1/sync/deltas?since_epoch_ms=123&limit=7'));

      expect(consulta.chamadas.single, (desde: 123, limite: 7));
    });

    test('responde com o contrato que o app Flutter lê', () async {
      final consulta = ConsultaFalsa(
        consolidado: [
          {
            '_id': '2026-08-01',
            'data': '2026-08-01',
            'metadados': {'sync_epoch_ms': 1795780800000, 'versao': 1},
          },
        ],
      );
      final api = montarApiDeTeste(consulta: consulta);

      final resposta = await api(pedidoGet('/api/v1/sync/deltas'));

      expect(await corpoJson(resposta), {
        'since_epoch_ms': 0,
        'latest_epoch_ms': 1795780800000,
        'has_updates': true,
        'has_more': false,
        'consolidado_diario_deltas': [
          {
            '_id': '2026-08-01',
            'data': '2026-08-01',
            'metadados': {'sync_epoch_ms': 1795780800000, 'versao': 1},
          },
        ],
        'operacao_linhas_deltas': <Object?>[],
      });
    });

    group('parâmetros inválidos', () {
      const invalidos = <(String, String)>[
        ('texto no cursor', '?since_epoch_ms=abc'),
        ('cursor negativo', '?since_epoch_ms=-1'),
        ('limite zero', '?limit=0'),
        ('limite acima do máximo', '?limit=1001'),
        ('limite com texto', '?limit=muitos'),
      ];

      for (final (descricao, consultaDaUrl) in invalidos) {
        test('$descricao responde 422 sem consultar o banco', () async {
          final consulta = ConsultaFalsa();
          final api = montarApiDeTeste(consulta: consulta);

          final resposta =
              await api(pedidoGet('/api/v1/sync/deltas$consultaDaUrl'));

          expect(resposta.statusCode, 422);
          expect(
            (await detalheDoErro(resposta))['code'],
            'INVALID_QUERY_PARAMETER',
          );
          expect(consulta.chamadas, isEmpty);
        });
      }
    });
  });
}
