import 'dart:convert';

import 'package:shelf/shelf.dart';

/// Falha esperada da API, com o status HTTP e o código estável que o app lê.
class ErroDeApi implements Exception {
  const ErroDeApi(
    this.status,
    this.codigo,
    this.mensagem, {
    this.cabecalhos = const {},
  });

  final int status;

  /// Código estável: o app compara por ele. Nunca muda de texto.
  final String codigo;

  /// Texto seguro para mostrar ao usuário.
  final String mensagem;

  /// Cabeçalhos extras da resposta (`Retry-After`, `WWW-Authenticate`).
  final Map<String, String> cabecalhos;
}

/// Resposta JSON com o tipo de conteúdo correto.
Response respostaJson(
  Object? corpo, {
  int status = 200,
  Map<String, String> cabecalhos = const {},
}) =>
    Response(
      status,
      body: jsonEncode(corpo),
      headers: {
        ...cabecalhos,
        'content-type': 'application/json; charset=utf-8',
      },
    );

/// Formato único de erro: `{"detail": {"code": ..., "message": ...}}`.
Response respostaDeErro(ErroDeApi erro) => respostaJson(
      {
        'detail': {'code': erro.codigo, 'message': erro.mensagem},
      },
      status: erro.status,
      cabecalhos: erro.cabecalhos,
    );

/// Converte exceções em respostas. Falhas inesperadas vão para o log e nunca
/// para o cliente, para não vazar detalhes internos.
Middleware tratarErros({
  required void Function(Object erro, StackTrace pilha) registrar,
}) =>
    (Handler interno) => (Request request) async {
          try {
            return await interno(request);
          } on ErroDeApi catch (erro) {
            return respostaDeErro(erro);
          } on Object catch (erro, pilha) {
            registrar(erro, pilha);
            return respostaDeErro(
              const ErroDeApi(
                500,
                'INTERNAL_ERROR',
                'Erro interno. Tente novamente ou contate o suporte.',
              ),
            );
          }
        };
