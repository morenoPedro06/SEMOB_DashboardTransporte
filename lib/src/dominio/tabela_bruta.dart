/// Tabela extraída de um relatório, com todas as células ainda como texto.
class TabelaBruta {
  TabelaBruta({
    required List<String> cabecalhos,
    required List<List<String>> linhas,
    List<InconsistenciaDeLinha> inconsistencias = const [],
  })  : cabecalhos = List.unmodifiable(cabecalhos),
        linhas = List.unmodifiable(linhas.map(List<String>.unmodifiable)),
        inconsistencias = List.unmodifiable(inconsistencias);

  /// Nomes das colunas, na ordem em que aparecem no relatório.
  final List<String> cabecalhos;

  /// Apenas as linhas com o número esperado de células.
  final List<List<String>> linhas;

  /// Linhas rejeitadas por terem número de células diferente do cabeçalho.
  final List<InconsistenciaDeLinha> inconsistencias;
}

/// Uma linha rejeitada pelo parser, com dados suficientes para localizá-la.
class InconsistenciaDeLinha {
  const InconsistenciaDeLinha({
    required this.numeroDaLinha,
    required this.primeiraCelula,
    required this.celulasEsperadas,
    required this.celulasEncontradas,
  });

  /// Posição (a partir de 1) entre as linhas com células de dados da tabela.
  final int numeroDaLinha;
  final String primeiraCelula;
  final int celulasEsperadas;
  final int celulasEncontradas;

  String get descricao =>
      'Linha $numeroDaLinha (começa com "$primeiraCelula"): '
      'esperadas $celulasEsperadas células, encontradas $celulasEncontradas.';
}