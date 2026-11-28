import 'package:semob_etl_api/src/infraestrutura/leitor_de_arquivo_env.dart';
import 'package:test/test.dart';

void main() {
  test('lê chaves, aspas, comentários, export e CRLF', () {
    final valores = interpretarEnv(
      '# comentario\r\nA=1\r\nB="dois palavras"\r\nexport C=\'tres\'\r\n'
      'D=a=b=c\r\n  E = com espaco  \r\nlinha sem igual\r\n',
    );
    expect(valores, {
      'A': '1',
      'B': 'dois palavras',
      'C': 'tres',
      'D': 'a=b=c',
      'E': 'com espaco',
    });
  });

  test('arquivo inexistente vira mapa vazio', () {
    expect(lerArquivoEnv('nao/existe/.env'), isEmpty);
  });
}
