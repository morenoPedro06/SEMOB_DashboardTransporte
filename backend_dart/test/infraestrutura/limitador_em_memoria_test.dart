import 'package:semob_etl_api/src/infraestrutura/limitador_em_memoria.dart';
import 'package:test/test.dart';

import '../apoio/autenticacao_de_teste.dart';

void main() {
  late RelogioFalso relogio;
  late LimitadorEmMemoria limitador;

  setUp(() {
    relogio = RelogioFalso();
    limitador = LimitadorEmMemoria(
      maximo: 2,
      janela: const Duration(minutes: 10),
      agora: relogio.call,
    );
  });

  test('bloqueia ao atingir o máximo, por chave', () {
    limitador..registrar('a')..registrar('a');
    expect(limitador.estaBloqueado('a'), isTrue);
    expect(limitador.estaBloqueado('b'), isFalse);
  });

  test('libera quando os eventos saem da janela', () {
    limitador..registrar('a')..registrar('a');
    relogio.avancar(const Duration(minutes: 10));
    expect(limitador.estaBloqueado('a'), isFalse);
  });

  test('zerar limpa a chave', () {
    limitador..registrar('a')..registrar('a')..zerar('a');
    expect(limitador.estaBloqueado('a'), isFalse);
  });

  test('segundosAteLiberar arredonda para cima e nunca é menor que 1', () {
    limitador.registrar('a');
    relogio.avancar(const Duration(seconds: 30));
    limitador.registrar('a');
    expect(limitador.segundosAteLiberar('a'), 570);
    relogio.avancar(const Duration(minutes: 9, seconds: 29, milliseconds: 500));
    expect(limitador.segundosAteLiberar('a'), 1);
    expect(limitador.segundosAteLiberar('livre'), 1);
  });
}
