import '../dominio/repositorio_de_codigos_pendentes.dart';

/// Códigos pendentes em memória. Dart roda num só thread, então cada método
/// é atômico sem trava. Perdem-se se a API reiniciar (o usuário pede outro).
class CodigosPendentesEmMemoria implements RepositorioDeCodigosPendentes {
  final _porEmail = <String, ({String codigo, DateTime expiraEm})>{};

  @override
  void guardar(String email, String codigo, {required DateTime expiraEm}) {
    _porEmail[email] = (codigo: codigo, expiraEm: expiraEm);
  }

  @override
  bool consumirSeValido(
    String email,
    String codigo, {
    required DateTime agora,
  }) {
    final pendente = _porEmail[email];
    if (pendente == null) return false;
    if (!agora.isBefore(pendente.expiraEm)) {
      _porEmail.remove(email);
      return false;
    }
    if (pendente.codigo != codigo) return false;
    _porEmail.remove(email); // uso único
    return true;
  }

  @override
  void descartar(String email, {String? codigo}) {
    if (codigo == null || _porEmail[email]?.codigo == codigo) {
      _porEmail.remove(email);
    }
  }
}
