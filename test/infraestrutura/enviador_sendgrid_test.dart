import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:semob_etl_api/src/infraestrutura/enviador_sendgrid.dart';
import 'package:test/test.dart';

void main() {
  EnviadorSendGrid enviadorCom(MockClient cliente) => EnviadorSendGrid(
        cliente: cliente,
        chaveDeApi: 'chave-falsa',
        remetente: 'painel@exemplo.com',
      );

  test('envia o código com a autenticação e o corpo esperados', () async {
    late http.Request recebido;
    final enviador = enviadorCom(MockClient((pedido) async {
      recebido = pedido;
      return http.Response('', 202);
    }));

    await enviador.enviar(email: 'ana@exemplo.com', codigo: 'ABCD1234');

    expect(recebido.url.toString(), 'https://api.sendgrid.com/v3/mail/send');
    expect(recebido.headers['authorization'], 'Bearer chave-falsa');
    final corpo = jsonDecode(recebido.body) as Map<String, Object?>;
    expect(corpo['subject'], 'Seu código de acesso ao Painel SEMOB');
    expect(corpo['from'], {'email': 'painel@exemplo.com', 'name': 'Painel SEMOB'});
    expect(recebido.body, contains('ABCD1234'));
    expect(recebido.body, contains('ana@exemplo.com'));
  });

  test('resposta fora de 2xx vira exceção', () async {
    final enviador =
        enviadorCom(MockClient((_) async => http.Response('', 401)));
    expect(
      () => enviador.enviar(email: 'a@x.com', codigo: 'ABCD1234'),
      throwsA(isA<EnvioDeEmailFalhouException>()),
    );
  });
}
