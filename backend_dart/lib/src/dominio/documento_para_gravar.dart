/// Coleções de destino dos documentos gerados pelo ETL.
enum Colecao {
  consolidadoDiario('consolidado_diario'),
  operacaoLinhas('operacao_linhas');

  const Colecao(this.nome);

  final String nome;
}

/// Contribuição de um relatório para um documento do banco.
///
/// Vários relatórios alimentam o mesmo documento. Ao gravar, cada caminho
/// informado em [campos] substitui só a si mesmo; o que outros relatórios
/// gravaram antes permanece. Listas são substituídas por inteiro.
class DocumentoParaGravar {
  DocumentoParaGravar({
    required this.colecao,
    required this.id,
    required Map<String, Object?> campos,
  }) : campos = Map.unmodifiable(campos);

  final Colecao colecao;
  final String id;
  final Map<String, Object?> campos;
}
