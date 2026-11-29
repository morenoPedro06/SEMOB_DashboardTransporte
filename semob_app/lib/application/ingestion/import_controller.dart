import 'package:flutter/foundation.dart';

import '../../domain/ingestion/ingestion_models.dart';
import '../../domain/ingestion/ingestion_ports.dart';

enum ImportStatus { idle, uploading, done, failed }

/// Estado da tela de importação: escolher arquivos, enviar, mostrar o
/// resultado e disparar a sincronização do painel.
class ImportController extends ChangeNotifier {
  ImportController({
    required IIngestionGateway gateway,
    required ReportPicker pickFiles,
    required String? Function() sessionToken,
    required Future<void> Function() onUploaded,
    required Future<void> Function() onSessionRejected,
    this.notify,
  })  : _gateway = gateway,
        _pickFiles = pickFiles,
        _sessionToken = sessionToken,
        _onUploaded = onUploaded,
        _onSessionRejected = onSessionRejected;

  final IIngestionGateway _gateway;
  final ReportPicker _pickFiles;
  final String? Function() _sessionToken;
  final Future<void> Function() _onUploaded;
  final Future<void> Function() _onSessionRejected;

  /// Aviso curto ao usuário (a UI decide como mostrar, ex.: toast).
  final void Function(String message, {required bool isError})? notify;

  ImportStatus _status = ImportStatus.idle;
  List<IngestionFileResult> _results = const [];
  String? _error;

  ImportStatus get status => _status;
  List<IngestionFileResult> get results => _results;
  String? get errorMessage => _error;
  bool get isUploading => _status == ImportStatus.uploading;

  Future<void> pickAndUpload() async {
    if (isUploading) return;
    final files = await _pickFiles();
    if (files.isEmpty) return;
    await upload(files);
  }

  Future<void> upload(List<PickedReport> files) async {
    final token = _sessionToken();
    if (token == null) {
      await _onSessionRejected();
      return;
    }
    _status = ImportStatus.uploading;
    _error = null;
    notifyListeners();
    try {
      _results = await _gateway.upload(files, sessionToken: token);
      _status = ImportStatus.done;
      notifyListeners();
      final rejected = _results.where((r) => r.hasRejections).length;
      notify?.call(
        rejected == 0
            ? '${_results.length} arquivo(s) importado(s) com sucesso.'
            : '${_results.length} arquivo(s) enviado(s); $rejected com rejeições.',
        isError: rejected > 0,
      );
      await _onUploaded();
    } on IngestionFailure catch (failure) {
      if (failure.sessionRejected) {
        _status = ImportStatus.idle;
        notifyListeners();
        await _onSessionRejected();
        return;
      }
      _status = ImportStatus.failed;
      _error = failure.message;
      notifyListeners();
      notify?.call(failure.message, isError: true);
    }
  }
}
