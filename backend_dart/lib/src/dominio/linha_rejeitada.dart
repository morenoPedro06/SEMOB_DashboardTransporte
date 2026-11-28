import 'tabela_bruta.dart';

/// Linha que não pôde ser aproveitada, com o motivo para mostrar ao usuário.
class LinhaRejeitada {
  const LinhaRejeitada({required this.primeiraCelula, required this.motivo});

  factory LinhaRejeitada.deInconsistencia(InconsistenciaDeLinha inconsistencia) =>
      LinhaRejeitada(
        primeiraCelula: inconsistencia.primeiraCelula,
        motivo: inconsistencia.descricao,
      );

  final String primeiraCelula;
  final String motivo;
}
