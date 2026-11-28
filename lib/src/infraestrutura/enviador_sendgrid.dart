import 'dart:convert';

import 'package:http/http.dart' as http;

import '../dominio/enviador_de_codigo.dart';

/// Falha ao entregar o e-mail (rede, chave recusada, etc.).
class EnvioDeEmailFalhouException implements Exception {
  const EnvioDeEmailFalhouException(this.status);

  final int status;

  @override
  String toString() => 'EnvioDeEmailFalhouException: SendGrid respondeu $status';
}

/// Envia o código pela API REST do SendGrid.
class EnviadorSendGrid implements EnviadorDeCodigo {
  EnviadorSendGrid({
    required this.cliente,
    required this.chaveDeApi,
    required this.remetente,
    this.limiteDeTempo = const Duration(seconds: 10),
  });

  static final _endereco = Uri.parse('https://api.sendgrid.com/v3/mail/send');

  final http.Client cliente;
  final String chaveDeApi;
  final String remetente;
  final Duration limiteDeTempo;

  @override
  Future<void> enviar({required String email, required String codigo}) async {
    final resposta = await cliente
        .post(
          _endereco,
          headers: {
            'authorization': 'Bearer $chaveDeApi',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'personalizations': [
              {
                'to': [
                  {'email': email},
                ],
              },
            ],
            'from': {'email': remetente, 'name': 'Painel SEMOB'},
            'subject': 'Seu código de acesso ao Painel SEMOB',
            'content': [
              {
                'type': 'text/plain',
                'value': 'Seu código de acesso é: $codigo\n\n'
                    'Ele vale por 10 minutos e só pode ser usado uma vez. '
                    'Se você não pediu este código, ignore esta mensagem.',
              },
            ],
          }),
        )
        .timeout(limiteDeTempo);
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw EnvioDeEmailFalhouException(resposta.statusCode);
    }
  }
}
