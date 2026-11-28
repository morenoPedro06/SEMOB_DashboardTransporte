import '../dominio/limitador_de_tentativas.dart';

/// Limitador de janela deslizante, em memória (instância única da API).
class LimitadorEmMemoria implements LimitadorDeTentativas {
  LimitadorEmMemoria({
    required this.maximo,
    required this.janela,
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final int maximo;
  final Duration janela;
  final DateTime Function() _agora;
  final _eventos = <String, List<DateTime>>{};

  @override
  bool estaBloqueado(String chave) => _recentes(chave).length >= maximo;

  @override
  void registrar(String chave) => _recentes(chave).add(_agora());

  @override
  void zerar(String chave) => _eventos.remove(chave);

  @override
  int segundosAteLiberar(String chave) {
    final recentes = _recentes(chave);
    if (recentes.length < maximo) return 1;
    // Libera quando o evento que ultrapassou o teto sair da janela.
    final decisivo = recentes[recentes.length - maximo];
    final restante = decisivo.add(janela).difference(_agora());
    final segundos = (restante.inMilliseconds / 1000).ceil();
    return segundos < 1 ? 1 : segundos;
  }

  /// Descarta o que já saiu da janela e devolve a lista viva da chave.
  List<DateTime> _recentes(String chave) {
    final limite = _agora().subtract(janela);
    final lista = _eventos.putIfAbsent(chave, () => <DateTime>[]);
    lista.removeWhere((momento) => !momento.isAfter(limite));
    return lista;
  }
}
