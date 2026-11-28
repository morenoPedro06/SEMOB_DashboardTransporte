enum SituacaoViagem {
  naoRealizada('_VIAG_NREALIZ_'),
  naoIniciada('_VIAG_NINIC_'),
  naoTerminada('_VIAG_NTERM_');

  const SituacaoViagem(this._marcador);
  final String _marcador;

  /// Devolve a situação indicada pelo nome do arquivo, ou `null` se o nome
  /// não segue nenhum dos padrões conhecidos (sem adivinhar).
  static SituacaoViagem? porNomeDeArquivo(String nomeArquivo) {
    final nome = nomeArquivo.toUpperCase();
    for (final situacao in values) {
      if (nome.contains(situacao._marcador)) return situacao;
    }
    return null;
  }
}