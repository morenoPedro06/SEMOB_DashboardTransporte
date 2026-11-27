import 'pagina_de_deltas.dart';

/// Porta de leitura para a sincronização incremental do app.
abstract interface class ConsultaDeDeltas {
  /// Documentos gravados depois de [desdeEpochMs], até [limite] por coleção.
  Future<PaginaDeDeltas> consultarDeltas(int desdeEpochMs, {int limite = 500});
}
