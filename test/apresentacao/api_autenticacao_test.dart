import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../apoio/api_de_teste.dart';
import '../apoio/autenticacao_de_teste.dart';

Request _post(String caminho, Object? corpo, {Map<String, String>? cabecalhos}) =>
    Request(
      'POST',
      Uri.parse('http://localhost/api/v1/auth/$caminho'),
      body: corpo is String ? corpo : jsonEncode(corpo),
      headers: cabecalhos,
    );

Future<void> _deixarEnvioTerminar() => Future<void>.delayed(Duration.zero);

void main() {
  late CenarioDeLogin cenario;
  late Handler api;

  setUp(() {
    cenario = cenarioDeLogin();
    api = montarApiDeTeste(login: cenario);
  });

  group('POST /auth/request-token', () {
    test('e-mail cadastrado: responde 202-like e envia o código depois', () async {
      final resposta = await api(_post('request-token', {'email': emailAutorizado}));

      expect(resposta.statusCode, 200);
      expect((await corpoJson(resposta))! as Map, containsPair('status', 'accepted'));
      await _deixarEnvioTerminar();
      expect(cenario.enviador.enviados.single.email, emailAutorizado);
    });

    test('e-mail desconhecido: resposta idêntica e nenhum envio', () async {
      final conhecido = await api(_post('request-token', {'email': emailAutorizado}));
      final desconhecido =
          await api(_post('request-token', {'email': 'intruso@exemplo.com'}));

      expect(desconhecido.statusCode, conhecido.statusCode);
      expect(await corpoJson(desconhecido), await corpoJson(conhecido));
      await _deixarEnvioTerminar();
      expect(cenario.enviador.enviados, hasLength(1));
    });

    test('4º pedido do mesmo e-mail: 429 com Retry-After', () async {
      for (var i = 0; i < 3; i++) {
        await api(_post('request-token', {'email': emailAutorizado}));
      }
      final resposta = await api(_post('request-token', {'email': emailAutorizado}));

      expect(resposta.statusCode, 429);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_TOO_MANY_ATTEMPTS');
      expect(int.parse(resposta.headers['retry-after']!), greaterThanOrEqualTo(1));
    });

    test('corpo inválido ou com campo extra: 422', () async {
      for (final corpo in [
        'não é json',
        <Object?>[],
        {'email': 'sem-arroba'},
        {'email': 42},
        {'email': emailAutorizado, 'extra': 1},
        <String, Object?>{},
      ]) {
        final resposta = await api(_post('request-token', corpo));
        expect(resposta.statusCode, 422, reason: '$corpo');
        expect((await detalheDoErro(resposta))['code'], 'INVALID_BODY');
      }
    });
  });

  group('POST /auth/verify-token', () {
    Future<void> pedirCodigo() async {
      await api(_post('request-token', {'email': emailAutorizado}));
      await _deixarEnvioTerminar();
    }

    test('código certo devolve o token de sessão', () async {
      await pedirCodigo();
      final resposta = await api(
        _post('verify-token', {'email': emailAutorizado, 'token': 'abcd1234'}),
      );

      expect(resposta.statusCode, 200);
      final corpo = (await corpoJson(resposta))! as Map<String, Object?>;
      expect(corpo['session_token'], isA<String>());
    });

    test('código errado: 401 AUTH_CODE_INVALID', () async {
      await pedirCodigo();
      final resposta = await api(
        _post('verify-token', {'email': emailAutorizado, 'token': 'ERRADO00'}),
      );
      expect(resposta.statusCode, 401);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_CODE_INVALID');
    });

    test('depois de 5 erros: 429 mesmo com o código certo', () async {
      await pedirCodigo();
      for (var i = 0; i < 5; i++) {
        await api(
          _post('verify-token', {'email': emailAutorizado, 'token': 'ERRADO00'}),
        );
      }
      final resposta = await api(
        _post('verify-token', {'email': emailAutorizado, 'token': 'ABCD1234'}),
      );
      expect(resposta.statusCode, 429);
    });

    test('token fora de 1-64 caracteres: 422', () async {
      for (final token in ['', 'A' * 65]) {
        final resposta = await api(
          _post('verify-token', {'email': emailAutorizado, 'token': token}),
        );
        expect(resposta.statusCode, 422, reason: token);
      }
    });
  });

  group('POST /auth/verify-session', () {
    Future<String> logar() async {
      await api(_post('request-token', {'email': emailAutorizado}));
      await _deixarEnvioTerminar();
      final resposta = await api(
        _post('verify-token', {'email': emailAutorizado, 'token': 'ABCD1234'}),
      );
      return ((await corpoJson(resposta))! as Map)['session_token']! as String;
    }

    test('sessão válida devolve o e-mail', () async {
      final sessao = await logar();
      final resposta = await api(_post('verify-session', {'session_token': sessao}));
      expect(resposta.statusCode, 200);
      expect(await corpoJson(resposta), {'email': emailAutorizado});
    });

    test('sessão inválida: 401 com WWW-Authenticate', () async {
      final resposta = await api(_post('verify-session', {'session_token': 'lixo'}));
      expect(resposta.statusCode, 401);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_SESSION_INVALID');
      expect(resposta.headers['www-authenticate'], 'Bearer');
    });

    test('sessão expirada: 401 AUTH_SESSION_EXPIRED', () async {
      final sessao = await logar();
      cenario.relogio.avancar(const Duration(days: 91));
      final resposta = await api(_post('verify-session', {'session_token': sessao}));
      expect(resposta.statusCode, 401);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_SESSION_EXPIRED');
    });

    test('acesso revogado: 403', () async {
      final sessao = await logar();
      cenario.lista.emails.clear();
      final resposta = await api(_post('verify-session', {'session_token': sessao}));
      expect(resposta.statusCode, 403);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_ACCESS_REVOKED');
    });
  });

  group('login não configurado', () {
    test('as rotas de login respondem 503 AUTH_NOT_CONFIGURED', () async {
      final semLogin = montarApiDeTeste(semLogin: true);
      final resposta =
          await semLogin(_post('request-token', {'email': emailAutorizado}));
      expect(resposta.statusCode, 503);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_NOT_CONFIGURED');
    });

    test('a ingestão fica fechada (503), não aberta', () async {
      final semLogin = montarApiDeTeste(semLogin: true);
      final resposta = await semLogin(
        pedidoMultipart(const [(campo: 'files', arquivo: 'a.html', conteudo: 'x')]),
      );
      expect(resposta.statusCode, 503);
    });
  });

  group('ingestão protegida', () {
    const arquivo = (campo: 'files', arquivo: 'a.html', conteudo: '<html></html>');

    test('sem Authorization: 401 AUTH_MISSING_CREDENTIALS', () async {
      final resposta = await api(pedidoMultipart([arquivo], semToken: true));
      expect(resposta.statusCode, 401);
      expect((await detalheDoErro(resposta))['code'], 'AUTH_MISSING_CREDENTIALS');
      expect(resposta.headers['www-authenticate'], 'Bearer');
    });

    test('token que não é Bearer ou é inválido: 401', () async {
      final invalido = await api(pedidoMultipart([arquivo], token: 'lixo'));
      expect(invalido.statusCode, 401);
      expect((await detalheDoErro(invalido))['code'], 'AUTH_SESSION_INVALID');
    });

    test('não grava nada quando a sessão é recusada', () async {
      final repo = RepositorioFalso();
      final protegida = montarApiDeTeste(repositorio: repo, login: cenario);
      await protegida(pedidoMultipart([arquivo], semToken: true));
      expect(repo.chamadas, isEmpty);
    });

    test('a sincronização continua aberta (somente leitura)', () async {
      final resposta = await api(pedidoGet('/api/v1/sync/deltas'));
      expect(resposta.statusCode, 200);
    });
  });
}
