import 'ingestion_models.dart';

/// Contrato com `POST /api/v1/admin/ingest`.
abstract interface class IIngestionGateway {
  Future<List<IngestionFileResult>> upload(
    List<PickedReport> files, {
    required String sessionToken,
  });
}

/// Abre o seletor de arquivos do sistema e devolve os relatórios lidos.
/// Lista vazia significa que o usuário cancelou.
typedef ReportPicker = Future<List<PickedReport>> Function();
