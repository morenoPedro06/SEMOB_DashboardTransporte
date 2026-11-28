/// Quem pode entrar no painel. O e-mail chega já normalizado.
abstract interface class ListaDeAutorizados {
  bool estaAutorizado(String email);
}
