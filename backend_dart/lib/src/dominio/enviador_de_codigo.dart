/// Entrega o código de acesso ao dono do e-mail. Lança se não conseguir.
abstract interface class EnviadorDeCodigo {
  Future<void> enviar({required String email, required String codigo});
}
