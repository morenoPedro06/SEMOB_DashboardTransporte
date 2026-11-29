/// Recusa ou falha ao falar com a API de login.
///
/// [code] é o código estável da API (`AUTH_CODE_INVALID`, ...) ou
/// [networkCode] quando nem chegou ao servidor.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message, {this.retryAfterSeconds});

  static const networkCode = 'NETWORK_UNAVAILABLE';
  static const _sessionCodes = {
    'AUTH_SESSION_INVALID',
    'AUTH_SESSION_EXPIRED',
    'AUTH_ACCESS_REVOKED',
    'AUTH_MISSING_CREDENTIALS',
  };

  final String code;
  final String message;
  final int? retryAfterSeconds;

  bool get isNetwork => code == networkCode;

  /// A sessão guardada não vale mais: é preciso entrar de novo.
  bool get invalidatesSession => _sessionCodes.contains(code);

  @override
  String toString() => 'AuthFailure($code)';
}
