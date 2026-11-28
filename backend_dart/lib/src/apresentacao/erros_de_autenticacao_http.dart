import '../dominio/erro_de_autenticacao.dart';
import 'erro_de_api.dart';

const _desafioBearer = {'www-authenticate': 'Bearer'};

/// Traduz uma recusa de autenticação no status e código que o app lê.
ErroDeApi erroDeApiDe(ErroDeAutenticacao erro) => switch (erro.codigo) {
      CodigoErroAutenticacao.codigoInvalido => const ErroDeApi(
          401,
          'AUTH_CODE_INVALID',
          'Código inválido ou expirado.',
        ),
      CodigoErroAutenticacao.sessaoInvalida => const ErroDeApi(
          401,
          'AUTH_SESSION_INVALID',
          'Sessão inválida — faça login novamente.',
          cabecalhos: _desafioBearer,
        ),
      CodigoErroAutenticacao.sessaoExpirada => const ErroDeApi(
          401,
          'AUTH_SESSION_EXPIRED',
          'Sessão expirada — faça login novamente.',
          cabecalhos: _desafioBearer,
        ),
      CodigoErroAutenticacao.acessoRevogado => const ErroDeApi(
          403,
          'AUTH_ACCESS_REVOKED',
          'Acesso revogado para este e-mail.',
        ),
      CodigoErroAutenticacao.tentativasDemais => ErroDeApi(
          429,
          'AUTH_TOO_MANY_ATTEMPTS',
          'Muitas tentativas. Tente novamente em instantes.',
          cabecalhos: {
            'retry-after': '${erro.tentarNovamenteEmSegundos ?? 1}',
          },
        ),
    };

const loginIndisponivel = ErroDeApi(
  503,
  'AUTH_NOT_CONFIGURED',
  'Login indisponível no momento.',
);
