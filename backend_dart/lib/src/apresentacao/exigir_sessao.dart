import 'package:shelf/shelf.dart';

import '../aplicacao/servico_de_autenticacao.dart';
import '../dominio/erro_de_autenticacao.dart';
import 'erro_de_api.dart';
import 'erros_de_autenticacao_http.dart';

/// Protege uma rota: exige `Authorization: Bearer <token de sessão>`.
///
/// Sem [servico] (login não configurado) a rota fica fechada com 503, em vez
/// de abrir por engano.
Middleware exigirSessao(ServicoDeAutenticacao? servico) =>
    (Handler interno) => (Request request) {
          if (servico == null) throw loginIndisponivel;
          final token = _tokenBearer(request.headers['authorization']);
          if (token == null) {
            throw const ErroDeApi(
              401,
              'AUTH_MISSING_CREDENTIALS',
              'Faça login para continuar.',
              cabecalhos: {'www-authenticate': 'Bearer'},
            );
          }
          try {
            servico.verificarSessao(token);
          } on ErroDeAutenticacao catch (erro) {
            throw erroDeApiDe(erro);
          }
          return interno(request);
        };

String? _tokenBearer(String? cabecalho) {
  if (cabecalho == null) return null;
  final partes = cabecalho.trim().split(RegExp(r'\s+'));
  if (partes.length != 2 || partes.first.toLowerCase() != 'bearer') return null;
  return partes.last;
}
