import 'dart:convert';
import 'dart:io';

import 'package:semob_etl_api/src/infraestrutura/fernet.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_de_arquivo_env.dart';
import 'package:semob_etl_api/src/infraestrutura/lista_de_autorizados_criptografada.dart';
import 'package:test/test.dart';

// Vetor gerado pela biblioteca `cryptography` do Python (chave descartável).
const _chave = 'M1l1_12dI2pOMX18bw8ePYC5Qsl8R0hiQr_t09ZZSg0=';
const _token =
    'gAAAAABrCai9OV0de7s8Iu7kf8n6kgYp4f--WwOV7Ge7ZntwYzmS4kKcf5V1uQYmNkYTrDI4N90NVPSPtwk261bVwsM_Q8hGGLoZBWI-1BMv9rhWtRnSC8tms9Ospi2QXNikLYS1sfibou_mwmq2B3U4-p9P0U61w7s3ATRm6M1AwpehIH1kcjMbEGWzBDwh2dqE50pqKrrv17hi53-0ePx1ubn7JjNT_Q==';

void main() {
  group('decifrarFernet', () {
    test('decifra um token produzido pelo Python', () {
      final texto = utf8.decode(decifrarFernet(chave: _chave, token: _token));
      expect(texto, contains('"emails"'));
      expect(texto, contains('Ana@Exemplo.com'));
    });

    test('recusa token adulterado', () {
      final adulterado = '${_token.substring(0, 60)}A${_token.substring(61)}';
      expect(
        () => decifrarFernet(chave: _chave, token: adulterado),
        throwsA(isA<FernetInvalidoException>()),
      );
    });

    test('recusa chave errada e entradas malformadas', () {
      final outra = base64Url.encode(List.filled(32, 7));
      for (final (chave, token) in [
        (outra, _token),
        ('curta', _token),
        (_chave, 'lixo'),
        (_chave, '***'),
      ]) {
        expect(
          () => decifrarFernet(chave: chave, token: token),
          throwsA(isA<FernetInvalidoException>()),
          reason: '$chave / $token',
        );
      }
    });
  });

  group('ListaDeAutorizadosCriptografada', () {
    test('normaliza e-mails e ignora os inativos', () {
      final lista = ListaDeAutorizadosCriptografada.deTexto(
        utf8.decode(decifrarFernet(chave: _chave, token: _token)),
      );
      expect(lista.estaAutorizado('ana@exemplo.com'), isTrue);
      expect(lista.estaAutorizado('  ANA@EXEMPLO.COM'), isTrue);
      expect(lista.estaAutorizado('off@exemplo.com'), isFalse);
      expect(lista.estaAutorizado('outro@exemplo.com'), isFalse);
    });

    test(
      'o arquivo real em segredos/ abre com a chave do .env',
      () {
        final env = lerArquivoEnv('.env');
        final lista = ListaDeAutorizadosCriptografada.carregar(
          caminho: 'segredos/emails_allowlist.enc',
          chave: env['ALLOWLIST_ENCRYPTION_KEY']!,
        );
        expect(lista.estaAutorizado('ninguem-cadastrado@exemplo.com'), isFalse);
      },
      skip: File('.env').existsSync() &&
              File('segredos/emails_allowlist.enc').existsSync()
          ? false
          : 'sem .env/segredos locais',
    );
  });
}
