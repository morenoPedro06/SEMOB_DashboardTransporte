import 'package:semob_etl_api/src/apresentacao/configuracao.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../apoio/api_de_teste.dart';

void main() {
  group('CORS', () {
    test('sem origens configuradas, libera localhost em qualquer porta', () async {
      final api = montarApiDeTeste();

      final resposta = await api(
        pedidoGet(
          '/api/v1/sync/deltas',
          cabecalhos: {'origin': 'http://localhost:51234'},
        ),
      );

      expect(
        resposta.headers['access-control-allow-origin'],
        'http://localhost:51234',
      );
    });

    test('origem desconhecida não recebe cabeçalhos de CORS', () async {
      final api = montarApiDeTeste();

      final resposta = await api(
        pedidoGet(
          '/api/v1/sync/deltas',
          cabecalhos: {'origin': 'https://site-qualquer.example'},
        ),
      );

      expect(resposta.headers['access-control-allow-origin'], isNull);
    });

    test('com origens configuradas, só elas são liberadas', () async {
      final api = montarApiDeTeste(
        configuracao: configuracaoDeTeste(
          origensPermitidas: ['https://painel.exemplo'],
        ),
      );

      final permitida = await api(
        pedidoGet(
          '/api/v1/sync/deltas',
          cabecalhos: {'origin': 'https://painel.exemplo'},
        ),
      );
      final localhost = await api(
        pedidoGet(
          '/api/v1/sync/deltas',
          cabecalhos: {'origin': 'http://localhost:3000'},
        ),
      );

      expect(
        permitida.headers['access-control-allow-origin'],
        'https://painel.exemplo',
      );
      expect(localhost.headers['access-control-allow-origin'], isNull);
    });

    test('preflight de origem liberada responde 204 com métodos permitidos',
        () async {
      final api = montarApiDeTeste();

      final preflight = await api(
        Request(
          'OPTIONS',
          Uri.parse('http://localhost/api/v1/admin/ingest'),
          headers: {'origin': 'http://localhost:51234'},
        ),
      );

      expect(preflight.statusCode, 204);
      expect(preflight.headers['access-control-allow-methods'], 'GET, POST');
    });

    test('respostas de erro também levam o cabeçalho de CORS', () async {
      final api = montarApiDeTeste();

      final resposta = await api(
        pedidoGet(
          '/api/v1/sync/deltas?limit=0',
          cabecalhos: {'origin': 'http://localhost:51234'},
        ),
      );

      expect(resposta.statusCode, 422);
      expect(
        resposta.headers['access-control-allow-origin'],
        'http://localhost:51234',
      );
    });
  });

  group('Configuracao.doAmbiente', () {
    test('sem variáveis usa padrões seguros', () {
      final configuracao = Configuracao.doAmbiente({});

      expect(configuracao.uriDoMongo, 'mongodb://localhost:27017/semob_scs');
      expect(configuracao.host, 'localhost');
      expect(configuracao.porta, 8000);
      expect(configuracao.origensPermitidas, isEmpty);
      expect(configuracao.limiteDeBytes, 20 * 1024 * 1024);
      expect(configuracao.limiteDeArquivos, 20);
    });

    test('lê as variáveis informadas', () {
      final configuracao = Configuracao.doAmbiente({
        'MONGO_URI': 'mongodb://banco:27017/outro',
        'HOST': '0.0.0.0',
        'PORT': '9000',
        'MAX_UPLOAD_MB': '5',
        'MAX_UPLOAD_FILES': '2',
        'CORS_ALLOWED_ORIGINS': 'https://a.exemplo/, https://b.exemplo',
      });

      expect(configuracao.uriDoMongo, 'mongodb://banco:27017/outro');
      expect(configuracao.host, '0.0.0.0');
      expect(configuracao.porta, 9000);
      expect(configuracao.limiteDeBytes, 5 * 1024 * 1024);
      expect(configuracao.limiteDeArquivos, 2);
      expect(
        configuracao.origensPermitidas,
        ['https://a.exemplo', 'https://b.exemplo'],
      );
    });

    test("recusa '*' nas origens de CORS", () {
      expect(
        () => Configuracao.doAmbiente({'CORS_ALLOWED_ORIGINS': '*'}),
        throwsFormatException,
      );
    });

    for (final (nome, valor) in const [
      ('PORT', 'abc'),
      ('PORT', '0'),
      ('PORT', '70000'),
      ('MAX_UPLOAD_MB', '0'),
      ('MAX_UPLOAD_FILES', '-1'),
    ]) {
      test('$nome=$valor é recusado', () {
        expect(
          () => Configuracao.doAmbiente({nome: valor}),
          throwsFormatException,
        );
      });
    }
  });
}
