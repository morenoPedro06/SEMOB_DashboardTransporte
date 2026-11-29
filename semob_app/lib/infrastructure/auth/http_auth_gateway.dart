import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/auth/auth_failure.dart';
import '../../domain/auth/auth_ports.dart';

/// [IAuthGateway] sobre HTTP. Converte o formato de erro da API
/// (`{"detail": {"code", "message"}}`) em [AuthFailure].
class HttpAuthGateway implements IAuthGateway {
  HttpAuthGateway({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<void> requestCode(String email) async {
    await _post('request-token', {'email': email});
  }

  @override
  Future<String> verifyCode({
    required String email,
    required String code,
  }) async {
    final body = await _post('verify-token', {'email': email, 'token': code});
    return body['session_token'] as String;
  }

  @override
  Future<String> verifySession(String sessionToken) async {
    final body = await _post('verify-session', {'session_token': sessionToken});
    return body['email'] as String;
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, Object?> body,
  ) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$baseUrl/api/v1/auth/$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on Object {
      throw const AuthFailure(
        AuthFailure.networkCode,
        'Não foi possível conectar ao servidor. Verifique a rede e tente '
        'novamente.',
      );
    }

    final decoded = _decode(response);
    if (response.statusCode == 200) return decoded;

    final detail = decoded['detail'];
    final code = detail is Map ? detail['code'] as String? : null;
    final message = detail is Map ? detail['message'] as String? : null;
    throw AuthFailure(
      code ?? 'HTTP_${response.statusCode}',
      message ?? 'Erro inesperado (HTTP ${response.statusCode}).',
      retryAfterSeconds: int.tryParse(response.headers['retry-after'] ?? ''),
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : {};
    } on FormatException {
      return {};
    }
  }
}
