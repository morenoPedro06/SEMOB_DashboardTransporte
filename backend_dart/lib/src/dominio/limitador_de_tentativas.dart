/// Janela deslizante de eventos por chave (e-mail ou IP).
abstract interface class LimitadorDeTentativas {
  bool estaBloqueado(String chave);
  void registrar(String chave);
  void zerar(String chave);

  /// Segundos até a chave ser liberada; no mínimo 1.
  int segundosAteLiberar(String chave);
}
