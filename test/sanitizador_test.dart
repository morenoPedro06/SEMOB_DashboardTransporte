import 'package:semob_etl_api/src/dominio/sanitizador.dart';
import 'package:test/test.dart';

void main() {
  
    group('converterMesEDiaParaIso', () {
    final casos = <(String?, String?, String?)>[
      ('2026-08', '01', '2026-08-01'),
      ('2026-08', '31', '2026-08-31'),
      ('2024-02', '29', '2024-02-29'), // ano bissexto
      (' 2026-08 ', ' 05 ', '2026-08-05'),
      ('2026-08', 'Total Mês', null), // rodapé
      ('2026-08', '', null),
      ('2026-08', null, null),
      (null, '', null),
    ];

    for (final (mes, dia, esperado) in casos) {
      test('mês <$mes> e dia <$dia> resultam em $esperado', () {
        expect(Sanitizador.converterMesEDiaParaIso(mes, dia), esperado);
      });
    }

    for (final (mes, dia) in <(String?, String?)>[
      ('2026-08', '32'),
      ('2026-02', '30'),
      ('2026-13', '01'),
      ('2026/08', '01'),
      ('2026-08', 'abc'),
      (null, '01'),
    ]) {
      test('mês <$mes> e dia <$dia> lançam FormatException', () {
        expect(
          () => Sanitizador.converterMesEDiaParaIso(mes, dia),
          throwsFormatException,
        );
      });
    }
  });


  group('limparDecimal: valores válidos', () {
    final casos = <(Object?, double?)>[
      ('1.803,2', 1803.2),
      ('1803,2', 1803.2),
      ('1.803.456,75', 1803456.75),
      (' 12,5 ', 12.5),
      ('-3,5', -3.5),
      ('-1.803,2', -1803.2),
      ('1.803', 1803.0),
      ('1.803.456', 1803456.0),
      (1803.2, 1803.2),
      (5, 5.0),
      (0, 0.0),
      ('0', 0.0),
      ('0,0', 0.0),
      (null, null),
      ('', null),
      ('   ', null),
    ];

    for (final (entrada, esperado) in casos) {
      test('entrada <$entrada> resulta em $esperado', () {
        final resultado = Sanitizador.limparDecimal(entrada);

        expect(resultado, esperado);
      });
    }
  });

  group('limparDecimal: texto fora do formato', () {
    const textosInvalidos = [
      'abc',
      '1803.2', 
      '1.8', 
      '1.80,3', 
      '1,803.2', 
      '1,2,3', 
      '--3',
      ',5', 
      '5,', 
    ];

    for (final texto in textosInvalidos) {
      test('"$texto" lança FormatException', () {
        expect(
          () => Sanitizador.limparDecimal(texto),
          throwsFormatException,
        );
      });
    }
  });

  group('limparDecimal: tipo inesperado', () {
    test('uma lista lança ArgumentError', () {
      expect(() => Sanitizador.limparDecimal([1]), throwsArgumentError);
    });
  });

  group('limparInteiro', () {
    final casos = <(Object?, int?)>[
      ('32.343', 32343),
      ('   7.701', 7701),
      ('1.234.567', 1234567),
      ('1234', 1234),
      ('-5', -5),
      ('0', 0),
      (42, 42),
      (5.0, 5),
      (null, null),
      ('', null),
      ('   ', null),
    ];

    for (final (entrada, esperado) in casos) {
      test('entrada <$entrada> resulta em $esperado', () {
        expect(Sanitizador.limparInteiro(entrada), esperado);
      });
    }

    for (final invalido in <Object>[
      'abc',
      '12,5',
      '1.23',
      '1.2345',
      '12.34',
      5.5,
    ]) {
      test('<$invalido> lança FormatException', () {
        expect(
          () => Sanitizador.limparInteiro(invalido),
          throwsFormatException,
        );
      });
    }

    test('uma lista lança ArgumentError', () {
      expect(() => Sanitizador.limparInteiro([1]), throwsArgumentError);
    });
  });

  group('converterDataParaIso', () {
    final casos = <(String?, String?)>[
      ('01/09/2026', '2026-09-01'),
      ('2026-09-01', '2026-09-01'),
      (' 15/12/2026 ', '2026-12-15'),
      ('29/02/2024', '2024-02-29'), // ano bissexto
      (null, null),
      ('', null),
      ('Total Geral', null), // rodapé do relatório
      ('Total Mês', null),
    ];

    for (final (entrada, esperado) in casos) {
      test('entrada <$entrada> resulta em $esperado', () {
        expect(Sanitizador.converterDataParaIso(entrada), esperado);
      });
    }

    for (final invalido in [
      '31/02/2026', // dia inexistente
      '29/02/2025', // não bissexto
      '32/01/2026',
      '1/9/2026', // sem zero à esquerda
      '2026/09/01', // separador errado
      'abc',
    ]) {
      test('"$invalido" lança FormatException', () {
        expect(
          () => Sanitizador.converterDataParaIso(invalido),
          throwsFormatException,
        );
      });
    }
  });

  group('extrairFaixaHoraria', () {
    final casos = <(Object?, int?)>[
      ('4hs', 4),
      ('12hs', 12),
      ('0hs', 0),
      ('23hs', 23),
      (' 4 hs ', 4),
      ('4HS', 4),
      ('4', 4),
      (7, 7),
      (null, null),
      ('', null),
    ];

    for (final (entrada, esperado) in casos) {
      test('entrada <$entrada> resulta em $esperado', () {
        expect(Sanitizador.extrairFaixaHoraria(entrada), esperado);
      });
    }

    for (final invalido in <Object>['24hs', 'abc', 'hs', '-1hs', 24, -1]) {
      test('<$invalido> lança FormatException', () {
        expect(
          () => Sanitizador.extrairFaixaHoraria(invalido),
          throwsFormatException,
        );
      });
    }

    test('uma lista lança ArgumentError', () {
      expect(() => Sanitizador.extrairFaixaHoraria([4]), throwsArgumentError);
    });
  });

  group('interpretarPartidas', () {
    final casos = <(Object?, List<int>)>[
      ('35 > 55 > 56', [35, 55, 56]),
      ('7', [7]),
      (' 35>55 ', [35, 55]),
      ('', <int>[]),
      (null, <int>[]),
      (<int>[], <int>[]),
      ([35, 55], [35, 55]),
      (['35', ' 55'], [35, 55]),
    ];

    for (final (entrada, esperado) in casos) {
      test('entrada <$entrada> resulta em $esperado', () {
        expect(Sanitizador.interpretarPartidas(entrada), esperado);
      });
    }

    for (final invalido in <Object>[
      '35 > x',
      '35 >',
      [35, 'x'],
      [-1],
    ]) {
      test('<$invalido> lança FormatException', () {
        expect(
          () => Sanitizador.interpretarPartidas(invalido),
          throwsFormatException,
        );
      });
    }

    test('um número solto lança ArgumentError', () {
      expect(() => Sanitizador.interpretarPartidas(5), throwsArgumentError);
    });
  });
}