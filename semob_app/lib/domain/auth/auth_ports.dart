/// Contrato com a API de login (`/api/v1/auth/*`).
abstract interface class IAuthGateway {
  /// Pede o código por e-mail. A API responde igual para qualquer e-mail.
  Future<void> requestCode(String email);

  /// Troca o código pelo token de sessão.
  Future<String> verifyCode({required String email, required String code});

  /// Confirma que a sessão ainda vale e devolve o e-mail dela.
  Future<String> verifySession(String sessionToken);
}

/// Onde o token de sessão fica guardado entre aberturas do app.
abstract interface class ISessionStore {
  Future<String?> read();
  Future<void> save(String sessionToken);
  Future<void> clear();
}
