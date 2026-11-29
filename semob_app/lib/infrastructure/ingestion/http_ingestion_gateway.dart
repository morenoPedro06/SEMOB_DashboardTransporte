import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../domain/ingestion/ingestion_models.dart';
import '../../domain/ingestion/ingestion_ports.dart';

/// [IIngestionGateway] sobre HTTP multipart (campo `files`, token Bearer).
class HttpIngestionGateway implements IIngestionGateway {
  HttpIngestionGateway({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(minutes: 3),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<List<IngestionFileResult>> upload(
    List<PickedReport> files, {
    required String sessionToken,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/v1/admin/ingest'),
    )..headers['Authorization'] = 'Bearer $sessionToken';
    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes('files', file.bytes, filename: file.name),
      );
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
    } on Object {
      throw const IngestionFailure(
        IngestionFailure.networkCode,
        'Não foi possível conectar ao servidor.',
      );
    }

    final body = _decode(response);
    if (response.statusCode == 200 && body is List) {
      return body.whereType<Map<String, dynamic>>().map(_fileResult).toList();
    }
    final detail = body is Map ? body['detail'] : null;
    throw IngestionFailure(
      (detail is Map ? detail['code'] as String? : null) ??
          'HTTP_${response.statusCode}',
      (detail is Map ? detail['message'] as String? : null) ??
          'Erro inesperado (HTTP ${response.statusCode}).',
    );
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  IngestionFileResult _fileResult(Map<String, dynamic> json) {
    final tables = (json['tabelas'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(
          (t) => IngestionTableResult(
            type: '${t['tipo'] ?? ''}',
            rowsRead: (t['linhas_lidas'] as num?)?.toInt() ?? 0,
            documentsGenerated: (t['documentos_gerados'] as num?)?.toInt() ?? 0,
            warning: t['aviso'] as String?,
          ),
        )
        .toList();
    return IngestionFileResult(
      fileName: '${json['nome_arquivo'] ?? ''}',
      documentsGenerated: (json['documentos_gerados'] as num?)?.toInt() ?? 0,
      documentsWritten: (json['documentos_gravados'] as num?)?.toInt() ?? 0,
      hasRejections: json['tem_rejeicoes'] as bool? ?? false,
      tables: tables,
    );
  }
}

/// Seletor real de arquivos `.html`/`.htm` (web, desktop e Android).
Future<List<PickedReport>> pickReportsFromSystem() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['html', 'htm'],
    allowMultiple: true,
    withData: true,
  );
  if (result == null) return const [];
  return [
    for (final f in result.files)
      if (f.bytes != null) PickedReport(name: f.name, bytes: f.bytes!),
  ];
}
