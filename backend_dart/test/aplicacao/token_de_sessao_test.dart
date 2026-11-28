import 'package:semob_etl_api/src/aplicacao/token_de_sessao.dart';
import 'package:semob_etl_api/src/dominio/erro_de_autenticacao.dart';
import 'package:test/test.dart';

void main() {
  final agora = DateTime.utc(2026, 11, 27, 12);
  final sessao = TokenDeSessao(segredo: 'segredo');

  CodigoErroAutenticacao? falha(void Function() acao) {
    try {
      acao();
    } on ErroDeAutenticacao catch (erro) {
      return erro.codigo;
    }
    return null;
  }

  test('o token emitido volta como o mesmo e-mail', () {
    final token = sessao.emitir('ana@exemplo.com', agora);
    expect(sessao.verificar(token, agora), 'ana@exemplo.com');
  });

  test('expira depois de 90 dias', () {
    final token = sessao.emitir('ana@exemplo.com', agora);
    final noLimite = agora.add(const Duration(days: 90));
    expect(sessao.verificar(token, noLimite), 'ana@exemplo.com');
    expect(
      falha(() => sessao.verificar(token, noLimite.add(const Duration(seconds: 2)))),
      CodigoErroAutenticacao.sessaoExpirada,
    );
  });

  test('assinatura adulterada ou segredo diferente é inválida', () {
    final token = sessao.emitir('ana@exemplo.com', agora);
    final partes = token.split('.');
    final adulterado = '${partes[0]}.${int.parse(partes[1]) + 1}.${partes[2]}';
    expect(
      falha(() => sessao.verificar(adulterado, agora)),
      CodigoErroAutenticacao.sessaoInvalida,
    );
    expect(
      falha(() => TokenDeSessao(segredo: 'outro').verificar(token, agora)),
      CodigoErroAutenticacao.sessaoInvalida,
    );
  });

  test('lixo no lugar do token é inválido, nunca uma exceção estranha', () {
    for (final lixo in ['', 'a.b', 'a.b.c', '!!.1.x', 'YQ==.abc.x']) {
      expect(
        falha(() => sessao.verificar(lixo, agora)),
        CodigoErroAutenticacao.sessaoInvalida,
        reason: lixo,
      );
    }
  });

  test('formato idêntico ao do Python (assinatura em hex minúsculo)', () {
    final token = sessao.emitir('ana@exemplo.com', agora);
    final partes = token.split('.');
    expect(partes, hasLength(3));
    expect(partes[2], matches(RegExp(r'^[0-9a-f]{64}$')));
  });
}
