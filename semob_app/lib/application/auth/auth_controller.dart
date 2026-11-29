import 'package:flutter/foundation.dart';

import '../../domain/auth/auth_failure.dart';
import '../../domain/auth/auth_ports.dart';

/// Em que ponto do login o usuário está.
enum AuthStage { restoring, askEmail, askCode, authenticated }

/// Estado do login em duas etapas: e-mail → código de 8 caracteres.
///
/// Ao abrir o app tenta reaproveitar a sessão salva. Se a API estiver fora
/// do ar, mantém a sessão (o app é offline-first e mostra o cache); se a API
/// a recusar, volta para o e-mail.
class AuthController extends ChangeNotifier {
  AuthController({required IAuthGateway gateway, required ISessionStore store})
      : _gateway = gateway,
        _store = store;

  final IAuthGateway _gateway;
  final ISessionStore _store;

  AuthStage _stage = AuthStage.restoring;
  String _email = '';
  String? _sessionToken;
  String? _error;
  bool _busy = false;

  AuthStage get stage => _stage;
  String get email => _email;
  String? get sessionToken => _sessionToken;
  String? get errorMessage => _error;
  bool get isBusy => _busy;

  Future<void> restoreSession() async {
    final saved = await _store.read();
    if (saved == null) {
      _stage = AuthStage.askEmail;
      notifyListeners();
      return;
    }
    try {
      _email = await _gateway.verifySession(saved);
      _sessionToken = saved;
      _stage = AuthStage.authenticated;
    } on AuthFailure catch (failure) {
      if (failure.isNetwork) {
        _sessionToken = saved;
        _stage = AuthStage.authenticated;
      } else {
        await _store.clear();
        _stage = AuthStage.askEmail;
      }
    }
    notifyListeners();
  }

  Future<void> submitEmail(String rawEmail) async {
    final email = rawEmail.trim();
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      _fail('Informe um e-mail válido.');
      return;
    }
    await _run(() async {
      await _gateway.requestCode(email);
      _email = email;
      _stage = AuthStage.askCode;
    });
  }

  Future<void> submitCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      _fail('Informe o código recebido por e-mail.');
      return;
    }
    await _run(() async {
      final token = await _gateway.verifyCode(email: _email, code: code);
      await _store.save(token);
      _sessionToken = token;
      _stage = AuthStage.authenticated;
    });
  }

  void backToEmail() {
    _stage = AuthStage.askEmail;
    _error = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await _store.clear();
    _sessionToken = null;
    _stage = AuthStage.askEmail;
    _error = null;
    notifyListeners();
  }

  /// A API recusou a sessão numa chamada protegida: volta para o login.
  Future<void> handleSessionRejected() async {
    await logout();
    _error = 'Sua sessão expirou. Entre novamente.';
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on AuthFailure catch (failure) {
      _error = _messageFor(failure);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _fail(String message) {
    _error = message;
    notifyListeners();
  }

  String _messageFor(AuthFailure failure) {
    final wait = failure.retryAfterSeconds;
    if (wait == null) return failure.message;
    final minutes = (wait / 60).ceil();
    return '${failure.message} Tente de novo em cerca de $minutes min.';
  }
}
