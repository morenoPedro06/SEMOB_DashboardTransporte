import 'dart:typed_data';

/// Arquivo de relatório escolhido pelo usuário, já lido em memória.
class PickedReport {
  const PickedReport({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Resumo de uma tabela dentro de um relatório processado pela API.
class IngestionTableResult {
  const IngestionTableResult({
    required this.type,
    required this.rowsRead,
    required this.documentsGenerated,
    this.warning,
  });

  final String type;
  final int rowsRead;
  final int documentsGenerated;
  final String? warning;
}

/// Resultado do processamento de um arquivo enviado.
class IngestionFileResult {
  const IngestionFileResult({
    required this.fileName,
    required this.documentsGenerated,
    required this.documentsWritten,
    required this.hasRejections,
    this.tables = const [],
  });

  final String fileName;
  final int documentsGenerated;
  final int documentsWritten;
  final bool hasRejections;
  final List<IngestionTableResult> tables;
}

/// Falha ao enviar relatórios. [code] é o da API (`INGEST_*`, `AUTH_*`) ou
/// [networkCode] quando nem chegou ao servidor.
class IngestionFailure implements Exception {
  const IngestionFailure(this.code, this.message);

  static const networkCode = 'NETWORK_UNAVAILABLE';
  static const _sessionCodes = {
    'AUTH_MISSING_CREDENTIALS',
    'AUTH_SESSION_INVALID',
    'AUTH_SESSION_EXPIRED',
    'AUTH_ACCESS_REVOKED',
  };

  final String code;
  final String message;

  /// A API recusou a sessão: o app deve voltar para o login.
  bool get sessionRejected => _sessionCodes.contains(code);

  @override
  String toString() => 'IngestionFailure($code)';
}
