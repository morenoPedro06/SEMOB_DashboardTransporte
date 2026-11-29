import 'package:flutter_test/flutter_test.dart';
import 'package:semob_app/application/auth/auth_controller.dart';
import 'package:semob_app/domain/auth/auth_failure.dart';
import 'package:semob_app/domain/auth/auth_ports.dart';

class _FakeGateway implements IAuthGateway {
  AuthFailure? sessionFailure;
  AuthFailure? codeFailure;
  String? requestedEmail;

  @override
  Future<void> requestCode(String email) async => requestedEmail = email;

  @override
  Future<String> verifyCode({required String email, required String code}) async {
    if (codeFailure != null) throw codeFailure!;
    return 'token-$code';
  }

  @override
  Future<String> verifySession(String sessionToken) async {
    if (sessionFailure != null) throw sessionFailure!;
    return 'a@b.com';
  }
}

class _FakeStore implements ISessionStore {
  String? token;
  @override
  Future<void> clear() async => token = null;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> save(String sessionToken) async => token = sessionToken;
}

void main() {
  late _FakeGateway gateway;
  late _FakeStore store;
  late AuthController auth;

  setUp(() {
    gateway = _FakeGateway();
    store = _FakeStore();
    auth = AuthController(gateway: gateway, store: store);
  });

  test('sem sessão salva, pede o e-mail', () async {
    await auth.restoreSession();
    expect(auth.stage, AuthStage.askEmail);
  });

  test('sessão válida autentica', () async {
    store.token = 't';
    await auth.restoreSession();
    expect(auth.stage, AuthStage.authenticated);
  });

  test('API fora do ar mantém a sessão (offline-first)', () async {
    store.token = 't';
    gateway.sessionFailure =
        const AuthFailure(AuthFailure.networkCode, 'sem rede');
    await auth.restoreSession();
    expect(auth.stage, AuthStage.authenticated);
    expect(store.token, 't');
  });

  test('sessão recusada limpa o token e volta ao e-mail', () async {
    store.token = 't';
    gateway.sessionFailure = const AuthFailure('AUTH_SESSION_EXPIRED', 'x');
    await auth.restoreSession();
    expect(auth.stage, AuthStage.askEmail);
    expect(store.token, isNull);
  });

  test('fluxo e-mail → código normaliza o código e salva o token', () async {
    await auth.submitEmail(' a@b.com ');
    expect(auth.stage, AuthStage.askCode);
    expect(gateway.requestedEmail, 'a@b.com');
    await auth.submitCode(' abcd1234 ');
    expect(auth.stage, AuthStage.authenticated);
    expect(store.token, 'token-ABCD1234');
  });

  test('e-mail inválido não chama a API', () async {
    await auth.restoreSession();
    await auth.submitEmail('semarroba');
    expect(auth.stage, AuthStage.askEmail);
    expect(auth.errorMessage, isNotNull);
    expect(gateway.requestedEmail, isNull);
  });

  test('código errado mostra o erro e continua na etapa do código', () async {
    await auth.submitEmail('a@b.com');
    gateway.codeFailure = const AuthFailure('AUTH_CODE_INVALID', 'Código inválido.');
    await auth.submitCode('ZZZZZZZZ');
    expect(auth.stage, AuthStage.askCode);
    expect(auth.errorMessage, 'Código inválido.');
  });
}
