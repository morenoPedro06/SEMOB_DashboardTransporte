import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../aplicacao/servico_de_autenticacao.dart';
import '../dominio/erro_de_autenticacao.dart';
import 'erro_de_api.dart';
import 'erros_de_autenticacao_http.dart';

/// `POST /api/v1/auth/*`: pedir código, trocar por sessão, validar sessão.
class RotasDeAutenticacao {
  RotasDeAutenticacao(this._servico);

  /// `null` quando o login não está configurado (responde 503).
  final ServicoDeAutenticacao? _servico;

  static const _mensagemDePedido =
      'Se este e-mail estiver cadastrado, enviaremos um código de acesso em '
      'instantes.';

  Future<Response> pedirCodigo(Request request) async {
    final corpo = await _corpo(request, {'email': (1, 254)});
    final servico = _exigirServico();
    final EntregaDeCodigo? entrega;
    try {
      entrega = servico.solicitarCodigo(
        _email(corpo['email']!),
        ip: _ipDe(request),
      );
    } on ErroDeAutenticacao catch (erro) {
      throw erroDeApiDe(erro);
    }
    // O envio sai depois da resposta: o tempo não revela se o e-mail existe.
    if (entrega != null) {
      final pronta = entrega;
      unawaited(Future(() => servico.enviarCodigo(pronta)));
    }
    return respostaJson({'status': 'accepted', 'message': _mensagemDePedido});
  }

  Future<Response> verificarCodigo(Request request) async {
    final corpo = await _corpo(request, {'email': (1, 254), 'token': (1, 64)});
    final servico = _exigirServico();
    try {
      final sessao = servico.verificarCodigo(
        _email(corpo['email']!),
        corpo['token']!,
        ip: _ipDe(request),
      );
      return respostaJson({'session_token': sessao});
    } on ErroDeAutenticacao catch (erro) {
      throw erroDeApiDe(erro);
    }
  }

  Future<Response> verificarSessao(Request request) async {
    final corpo = await _corpo(request, {'session_token': (1, 1024)});
    final servico = _exigirServico();
    try {
      return respostaJson({
        'email': servico.verificarSessao(corpo['session_token']!),
      });
    } on ErroDeAutenticacao catch (erro) {
      throw erroDeApiDe(erro);
    }
  }

  ServicoDeAutenticacao _exigirServico() =>
      _servico ?? (throw loginIndisponivel);

  /// Lê um objeto JSON só com os campos esperados (texto, com tamanho).
  Future<Map<String, String>> _corpo(
    Request request,
    Map<String, (int, int)> campos,
  ) async {
    const invalido = ErroDeApi(
      422,
      'INVALID_BODY',
      'Corpo da requisição inválido.',
    );
    final Object? decodificado;
    try {
      decodificado = jsonDecode(await request.readAsString());
    } on FormatException {
      throw invalido;
    }
    if (decodificado is! Map<String, Object?>) throw invalido;
    if (decodificado.keys.any((chave) => !campos.containsKey(chave))) {
      throw invalido;
    }
    final lidos = <String, String>{};
    for (final MapEntry(key: nome, value: (minimo, maximo)) in campos.entries) {
      final valor = decodificado[nome];
      if (valor is! String ||
          valor.length < minimo ||
          valor.length > maximo) {
        throw invalido;
      }
      lidos[nome] = valor;
    }
    return lidos;
  }

  String _email(String valor) {
    final arroba = valor.indexOf('@');
    if (arroba < 1 || arroba == valor.length - 1) {
      throw const ErroDeApi(422, 'INVALID_BODY', 'E-mail inválido.');
    }
    return valor;
  }

  /// IP da conexão. `X-Forwarded-For` NÃO é confiado: qualquer cliente
  /// poderia forjá-lo e fugir do limite por IP.
  String? _ipDe(Request request) {
    final info = request.context['shelf.io.connection_info'];
    return info is HttpConnectionInfo ? info.remoteAddress.address : null;
  }
}
