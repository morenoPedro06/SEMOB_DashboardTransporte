/// Códigos de login emitidos e ainda não usados (um por e-mail).
abstract interface class RepositorioDeCodigosPendentes {
  void guardar(String email, String codigo, {required DateTime expiraEm});

  /// Confere e consome numa só operação: o código só vale uma vez.
  bool consumirSeValido(String email, String codigo, {required DateTime agora});

  /// Com [codigo], só descarta se ainda for esse mesmo código.
  void descartar(String email, {String? codigo});
}
