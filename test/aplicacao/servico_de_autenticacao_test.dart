import 'package:semob_etl_api/src/aplicacao/servico_de_autenticacao.dart';
import 'package:semob_etl_api/src/dominio/erro_de_autenticacao.dart';
import 'package:test/test.dart';

import '../apoio/autenticacao_de_teste.dart';

void main() {
  CodigoErroAutenticacao? falha(void Function() acao) {
    try {
      acao();
    } on ErroDeAutenticacao catch (erro) {
      return erro.codigo;
    }
    return null;
  }

  group('solicitar código', () {
    test('e-mail autorizado gera entrega com código de 8 caracteres', () {
      final c = cenarioDeLogin();
      final entrega = c.servico.solicitarCodigo('  ANA@Exemplo.com ');
      expect(entrega?.email, emailAutorizado);
      expect(entrega?.codigo, 'ABCD1234');
    });

    test('e-mail desconhecido não gera entrega (e não dá erro)', () {
      final c = cenarioDeLogin();
      expect(c.servico.solicitarCodigo('intruso@exemplo.com'), isNull);
    });

    test('o limite por e-mail vale também para e-mail desconhecido', () {
      final c = cenarioDeLogin();
      for (var i = 0; i < 3; i++) {
        c.servico.solicitarCodigo('intruso@exemplo.com');
      }
      expect(
        falha(() => c.servico.solicitarCodigo('intruso@exemplo.com')),
        CodigoErroAutenticacao.tentativasDemais,
      );
    });

    test('o limite por IP bloqueia na 11ª tentativa, mesmo com e-mails diferentes', () {
      final c = cenarioDeLogin();
      for (var i = 0; i < 10; i++) {
        c.servico.solicitarCodigo('u$i@exemplo.com', ip: '1.2.3.4');
      }
      expect(
        falha(() => c.servico.solicitarCodigo('novo@exemplo.com', ip: '1.2.3.4')),
        CodigoErroAutenticacao.tentativasDemais,
      );
    });

    test('depois da janela de 10 minutos o limite libera', () {
      final c = cenarioDeLogin();
      for (var i = 0; i < 3; i++) {
        c.servico.solicitarCodigo(emailAutorizado);
      }
      c.relogio.avancar(const Duration(minutes: 10, seconds: 1));
      expect(c.servico.solicitarCodigo(emailAutorizado), isNotNull);
    });
  });

  group('enviar código', () {
    test('entrega pelo enviador', () async {
      final c = cenarioDeLogin();
      await c.servico.enviarCodigo(c.servico.solicitarCodigo(emailAutorizado)!);
      expect(c.enviador.enviados.single.codigo, 'ABCD1234');
    });

    test('se o envio falha: registra, não lança e descarta o código', () async {
      final c = cenarioDeLogin(enviador: EnviadorFalso(erro: StateError('rede')));
      await c.servico.enviarCodigo(c.servico.solicitarCodigo(emailAutorizado)!);
      expect(c.erros, hasLength(1));
      expect(
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ABCD1234')),
        CodigoErroAutenticacao.codigoInvalido,
      );
    });
  });

  group('verificar código', () {
    test('código certo devolve sessão válida', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      final sessao = c.servico.verificarCodigo(emailAutorizado, 'ABCD1234');
      expect(c.servico.verificarSessao(sessao), emailAutorizado);
    });

    test('aceita minúsculas e espaços ao redor', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      expect(
        () => c.servico.verificarCodigo(emailAutorizado, '  abcd1234 '),
        returnsNormally,
      );
    });

    test('o código é de uso único', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      c.servico.verificarCodigo(emailAutorizado, 'ABCD1234');
      expect(
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ABCD1234')),
        CodigoErroAutenticacao.codigoInvalido,
      );
    });

    test('o código expira em 10 minutos', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      c.relogio.avancar(const Duration(minutes: 10));
      expect(
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ABCD1234')),
        CodigoErroAutenticacao.codigoInvalido,
      );
    });

    test('código errado não consome o certo', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      falha(() => c.servico.verificarCodigo(emailAutorizado, 'ERRADO00'));
      expect(
        () => c.servico.verificarCodigo(emailAutorizado, 'ABCD1234'),
        returnsNormally,
      );
    });

    test('5 erros bloqueiam; depois disso nem o código certo passa', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      for (var i = 0; i < 5; i++) {
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ERRADO00'));
      }
      expect(
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ABCD1234')),
        CodigoErroAutenticacao.tentativasDemais,
      );
    });

    test('ao bloquear, o código pendente é descartado', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      for (var i = 0; i < 5; i++) {
        falha(() => c.servico.verificarCodigo(emailAutorizado, 'ERRADO00'));
      }
      expect(
        c.pendentes.consumirSeValido(
          emailAutorizado,
          'ABCD1234',
          agora: c.relogio.agora,
        ),
        isFalse,
      );
    });

    test('o sucesso zera o contador de falhas do e-mail', () {
      final c = cenarioDeLogin();
      for (var rodada = 0; rodada < 3; rodada++) {
        c.servico.solicitarCodigo(emailAutorizado);
        c.relogio.avancar(const Duration(minutes: 4));
        for (var i = 0; i < 3; i++) {
          falha(() => c.servico.verificarCodigo(emailAutorizado, 'ERRADO00'));
        }
        c.servico.verificarCodigo(emailAutorizado, 'ABCD1234');
      }
    });
  });

  group('verificar sessão', () {
    test('acesso revogado depois do login', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      final sessao = c.servico.verificarCodigo(emailAutorizado, 'ABCD1234');
      c.lista.emails.clear();
      expect(
        falha(() => c.servico.verificarSessao(sessao)),
        CodigoErroAutenticacao.acessoRevogado,
      );
    });

    test('sessão expira em 90 dias', () {
      final c = cenarioDeLogin()..servico.solicitarCodigo(emailAutorizado);
      final sessao = c.servico.verificarCodigo(emailAutorizado, 'ABCD1234');
      c.relogio.avancar(const Duration(days: 91));
      expect(
        falha(() => c.servico.verificarSessao(sessao)),
        CodigoErroAutenticacao.sessaoExpirada,
      );
    });
  });

  test('gerarCodigoDeLogin sorteia 8 caracteres de A-Z e 0-9', () {
    final codigos = {for (var i = 0; i < 50; i++) gerarCodigoDeLogin()};
    expect(codigos.length, greaterThan(40));
    expect(codigos, everyElement(matches(RegExp(r'^[A-Z0-9]{8}$'))));
  });
}
