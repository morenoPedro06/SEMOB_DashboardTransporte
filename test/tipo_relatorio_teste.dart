import 'package:semob_etl_api/src/dominio/detector_tipo_relatorio.dart';
import 'package:semob_etl_api/src/dominio/tipo_relatorio.dart';
import 'package:test/test.dart';

const _nomeGenerico = 'arquivo_qualquer';

void main() {
  group('detecção pelas colunas', () {
    final casos = <(String, List<String>, TipoRelatorio)>[
      ('FCV', ['manha_p', 'manha_r', 'tarde_p', 'noite_p'], TipoRelatorio.fcv),
      (
        'Passageiros',
        ['Catraca', 'Antecipados', 'Não Pagantes'],
        TipoRelatorio.passageiros,
      ),
      (
        'Resumo geral',
        ['kmProd', 'kmImprod', 'nrViagensProgr'],
        TipoRelatorio.resumoGeral,
      ),
      (
        'Partidas por faixa horária',
        ['Linha', 'Fx_Hor', 'Partidas'],
        TipoRelatorio.partidasFaixaHr,
      ),
      (
        'Resumo de linhas',
        ['Linha', 'kmTotal', 'nrViagens'],
        TipoRelatorio.resumoLinhas,
      ),
      (
        'Resumo por faixa horária',
        ['Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens'],
        TipoRelatorio.resumoFaixaHr,
      ),
    ];

    for (final (descricao, colunas, esperado) in casos) {
      test('$descricao resulta em $esperado', () {
        final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, colunas);

        expect(tipo, esperado);
      });
    }

    test('colunas extras além das exigidas não alteram o tipo', () {
      final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, [
        'Data',
        'manha_p',
        'manha_r',
        'tarde_p',
        'noite_p',
        'total',
      ]);

      expect(tipo, TipoRelatorio.fcv);
    });

    test('espaços ao redor dos nomes das colunas são ignorados', () {
      final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, [
        ' manha_p ',
        'manha_r',
        ' tarde_p',
        'noite_p ',
      ]);

      expect(tipo, TipoRelatorio.fcv);
    });

    test(
      'Fx_Hor, Nr_Veiculos e Nr_Viagens com Linha não é resumo por faixa',
      () {
        final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, [
          'Linha',
          'Fx_Hor',
          'Nr_Veiculos',
          'Nr_Viagens',
        ]);

        expect(tipo, TipoRelatorio.naoClassificado);
      },
    );
  });

  group('detecção pelo nome do arquivo (colunas vazias)', () {
    final casos = <(String, TipoRelatorio)>[
      ('Quinzenal_FCV_202609', TipoRelatorio.fcv),
      ('Passageiros_Quinzenal', TipoRelatorio.passageiros),
      ('Quinzenal_Resumo_FxHr_202609', TipoRelatorio.resumoFaixaHr),
      ('Quinzenal_Linhas_202609', TipoRelatorio.resumoLinhas),
      ('Quinzenal_FxHr_202609', TipoRelatorio.partidasFaixaHr),
      ('quinzenal_fcv_202609', TipoRelatorio.fcv), // sem diferenciar maiúsculas
    ];

    for (final (nome, esperado) in casos) {
      test('"$nome" resulta em $esperado', () {
        final tipo = DetectorTipoRelatorio.detectar(nome, const []);

        expect(tipo, esperado);
      });
    }
  });

  group('prioridade e casos não classificados', () {
    test('as colunas vencem o nome do arquivo', () {
      final tipo = DetectorTipoRelatorio.detectar('Passageiros_Quinzenal', [
        'manha_p',
        'manha_r',
        'tarde_p',
        'noite_p',
      ]);

      expect(tipo, TipoRelatorio.fcv);
    });

    test('Linha e kmProd sem as demais colunas não é classificado', () {
      final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, [
        'Linha',
        'kmProd',
      ]);

      expect(tipo, TipoRelatorio.naoClassificado);
    });

    test('nome genérico e sem colunas não é classificado', () {
      final tipo = DetectorTipoRelatorio.detectar(_nomeGenerico, const []);

      expect(tipo, TipoRelatorio.naoClassificado);
    });

    test('nome de resumo geral ("Mensal_202607") não é classificado', () {
      final tipo = DetectorTipoRelatorio.detectar('Mensal_202607', const []);

      expect(tipo, TipoRelatorio.naoClassificado);
    });
  });
}
