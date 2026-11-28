import '../dominio/linha_rejeitada.dart';
import '../dominio/tipo_relatorio.dart';

/// O que aconteceu com uma tabela do arquivo.
class ResultadoDaTabela {
  const ResultadoDaTabela({
    required this.tipo,
    required this.linhasLidas,
    required this.documentosGerados,
    this.linhasRejeitadas = const [],
    this.aviso,
  });

  final TipoRelatorio tipo;
  final int linhasLidas;
  final int documentosGerados;
  final List<LinhaRejeitada> linhasRejeitadas;

  /// Preenchido quando a tabela foi lida mas não gerou documentos.
  final String? aviso;
}

/// O que aconteceu com o arquivo inteiro.
class ResultadoIngestao {
  ResultadoIngestao({
    required this.nomeArquivo,
    required List<ResultadoDaTabela> tabelas,
    this.documentosGravados = 0,
  })  : assert(documentosGravados >= 0),
        tabelas = List.unmodifiable(tabelas);

  final String nomeArquivo;
  final List<ResultadoDaTabela> tabelas;
  final int documentosGravados;

  int get documentosGerados =>
      tabelas.fold(0, (soma, tabela) => soma + tabela.documentosGerados);

  List<LinhaRejeitada> get linhasRejeitadas =>
      [for (final tabela in tabelas) ...tabela.linhasRejeitadas];

  bool get temRejeicoes => linhasRejeitadas.isNotEmpty;
}
