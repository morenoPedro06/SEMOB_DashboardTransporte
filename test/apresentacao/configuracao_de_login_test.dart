import 'package:semob_etl_api/src/apresentacao/configuracao.dart';
import 'package:test/test.dart';

void main() {
  group('Configuracao.uriComBanco', () {
    for (final (uri, esperado) in const [
      ('mongodb+srv://u:p@h.net/', 'mongodb+srv://u:p@h.net/semob'),
      ('mongodb://localhost:27018', 'mongodb://localhost:27018/semob'),
      ('mongodb://h/outro', 'mongodb://h/outro'),
      (
        'mongodb+srv://u:p@h.net/?retryWrites=true',
        'mongodb+srv://u:p@h.net/semob?retryWrites=true',
      ),
      ('mongodb://h?x=1', 'mongodb://h/semob?x=1'),
    ]) {
      test(uri, () => expect(Configuracao.uriComBanco(uri, 'semob'), esperado));
    }

    test('sem MONGO_DB, a URI fica como está', () {
      expect(Configuracao.uriComBanco('mongodb://h', null), 'mongodb://h');
      expect(Configuracao.uriComBanco('mongodb://h', ' '), 'mongodb://h');
    });
  });

  group('ConfiguracaoDeLogin', () {
    const completo = {
      'SESSION_SECRET_KEY': 's',
      'ALLOWLIST_ENCRYPTION_KEY': 'k',
      'SENDGRID_API_KEY': 'g',
      'SENDGRID_FROM_EMAIL': 'a@x.com',
    };

    test('com tudo definido, usa o caminho padrão da lista', () {
      final login = ConfiguracaoDeLogin.doAmbiente(completo)!;
      expect(login.caminhoDaAllowlist, 'segredos/emails_allowlist.enc');
    });

    test('ALLOWLIST_ENCRYPTED_PATH muda o caminho', () {
      final login = ConfiguracaoDeLogin.doAmbiente({
        ...completo,
        'ALLOWLIST_ENCRYPTED_PATH': 'outro.enc',
      })!;
      expect(login.caminhoDaAllowlist, 'outro.enc');
    });

    for (final faltando in completo.keys) {
      test('sem $faltando o login fica desligado', () {
        final ambiente = {...completo}..remove(faltando);
        expect(ConfiguracaoDeLogin.doAmbiente(ambiente), isNull);
        expect(Configuracao.doAmbiente(ambiente).login, isNull);
      });
    }

    test('valor vazio conta como ausente', () {
      expect(
        ConfiguracaoDeLogin.doAmbiente({...completo, 'SESSION_SECRET_KEY': ' '}),
        isNull,
      );
    });
  });
}
