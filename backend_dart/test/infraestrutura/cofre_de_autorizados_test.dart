import 'dart:convert';
import 'dart:io';

import 'package:semob_etl_api/src/infraestrutura/cofre_de_autorizados.dart';
import 'package:semob_etl_api/src/infraestrutura/fernet.dart';
import 'package:semob_etl_api/src/infraestrutura/lista_de_autorizados_criptografada.dart';
import 'package:test/test.dart';

// Chave 0..31 e token gerados pelo Python com IV e hora fixos.
final _chave = base64Url.encode(List.generate(32, (i) => i));
const _tokenDoPython = 'gAAAAABlU_EAZGVmZ2hpamtsbW5vcHFyc8iOtpCCXxcQ6G89R8Li_WzcysuxJGBYtvXj4bXbt3fEDnC_-HRch5kIB7_hQiCOnw==';

void main() {
  group('cifrarFernet', () {
    test('gera exatamente os mesmos bytes que o Python', () {
      final token = cifrarFernet(
        chave: _chave,
        texto: utf8.encode('{"emails":[]}'),
        agora: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
        iv: List.generate(16, (i) => 100 + i),
      );
      expect(token, _tokenDoPython);
    });

    test('ida e volta com IV sorteado', () {
      final token = cifrarFernet(chave: _chave, texto: utf8.encode('olá, ç ã'));
      expect(utf8.decode(decifrarFernet(chave: _chave, token: token)), 'olá, ç ã');
      expect(token, isNot(cifrarFernet(chave: _chave, texto: utf8.encode('olá, ç ã'))));
    });

    test('gerarChaveFernet produz chave válida de 32 bytes', () {
      final chave = gerarChaveFernet();
      expect(base64Url.decode(chave), hasLength(32));
      final token = cifrarFernet(chave: chave, texto: [1, 2, 3]);
      expect(decifrarFernet(chave: chave, token: token), [1, 2, 3]);
    });
  });

  group('edição da lista', () {
    const ana = Autorizado(email: 'ana@x.com', nome: 'Ana', cargo: 'Diretora');

    test('adicionar inclui; repetir o e-mail atualiza e reativa', () {
      var lista = adicionarAutorizado([], ana);
      lista = definirAcesso(lista, 'ANA@x.com', ativo: false)!;
      expect(lista.single.ativo, isFalse);

      lista = adicionarAutorizado(lista, const Autorizado(email: 'ana@x.com'));
      expect(lista, hasLength(1));
      expect(lista.single.ativo, isTrue);
      expect(lista.single.nome, 'Ana'); // vazio não apaga o que já havia
    });

    test('definirAcesso devolve null para e-mail desconhecido', () {
      expect(definirAcesso([ana], 'z@x.com', ativo: false), isNull);
    });
  });

  group('arquivo cifrado', () {
    late Directory pasta;

    setUp(() => pasta = Directory.systemTemp.createTempSync('cofre'));
    tearDown(() => pasta.deleteSync(recursive: true));

    test('arquivo inexistente é lista vazia', () {
      final caminho = '${pasta.path}/nao-existe.enc';
      expect(lerCofre(caminho: caminho, chave: _chave), isEmpty);
    });

    test('grava, relê e a API enxerga só os ativos', () {
      final caminho = '${pasta.path}/sub/lista.enc';
      gravarCofre(
        caminho: caminho,
        chave: _chave,
        autorizados: const [
          Autorizado(email: 'ana@x.com', nome: 'Ana'),
          Autorizado(email: 'off@x.com', ativo: false),
        ],
      );

      final lida = lerCofre(caminho: caminho, chave: _chave);
      expect(lida.map((a) => a.email), ['ana@x.com', 'off@x.com']);
      expect(File('$caminho.tmp').existsSync(), isFalse);

      final lista = ListaDeAutorizadosCriptografada.carregar(
        caminho: caminho,
        chave: _chave,
      );
      expect(lista.estaAutorizado('ana@x.com'), isTrue);
      expect(lista.estaAutorizado('off@x.com'), isFalse);
    });

    test('chave errada não abre o arquivo', () {
      final caminho = '${pasta.path}/lista.enc';
      gravarCofre(caminho: caminho, chave: _chave, autorizados: const []);
      expect(
        () => lerCofre(caminho: caminho, chave: gerarChaveFernet()),
        throwsA(isA<FernetInvalidoException>()),
      );
    });
  });
}
