import 'package:semob_etl_api/src/dominio/documento_para_gravar.dart';
import 'package:semob_etl_api/src/infraestrutura/construtor_de_atualizacao.dart';
import 'package:test/test.dart';

DocumentoParaGravar _documento(Map<String, Object?> campos) =>
    DocumentoParaGravar(
      colecao: Colecao.consolidadoDiario,
      id: '2026-08-01',
      campos: campos,
    );

void main() {
  group('achatarCampos', () {
    test('mapas aninhados viram caminhos com ponto', () {
      final achatado = achatarCampos({
        'data': '2026-08-01',
        'viagens': {
          'programadas': 900,
          'fcv_periodos': {
            'manha': {'programadas': 372},
          },
        },
      });

      expect(achatado, {
        'data': '2026-08-01',
        'viagens.programadas': 900,
        'viagens.fcv_periodos.manha.programadas': 372,
      });
    });

    test('lista é folha: substituída por inteiro, sem virar caminhos', () {
      final achatado = achatarCampos({
        'faixas_horarias': [
          {'hora': 4, 'partidas_minutos': [35, 55]},
        ],
      });

      expect(achatado.keys, ['faixas_horarias']);
      expect(achatado['faixas_horarias'], isA<List<Object?>>());
    });

    test('valor nulo é mantido para limpar o dado antigo', () {
      expect(achatarCampos({'viagens': {'diferenca': null}}), {
        'viagens.diferenca': null,
      });
    });

    test('relatórios diferentes do mesmo dia usam caminhos que não colidem', () {
      final fcv = achatarCampos({
        'viagens': {
          'fcv_periodos': {
            'manha': {'programadas': 372},
          },
        },
      });
      final passageiros = achatarCampos({
        'passageiros': {'total': 1250},
      });

      expect(fcv.keys.toSet().intersection(passageiros.keys.toSet()), isEmpty);
    });
  });

  group('montarAtualizacao', () {
    final agora = DateTime.utc(2026, 11, 27, 12, 30, 15, 250);

    test(r'$set traz os campos achatados e os metadados de sincronização', () {
      final atualizacao = montarAtualizacao(
        _documento({
          'data': '2026-08-01',
          'passageiros': {'total': 1250},
        }),
        agora: agora,
        arquivoOrigem: 'Passageiros_Mensal.html',
      );

      expect(atualizacao[r'$set'], {
        'data': '2026-08-01',
        'passageiros.total': 1250,
        'metadados.atualizado_em': '2026-11-27T12:30:15.250Z',
        'metadados.sync_epoch_ms': agora.millisecondsSinceEpoch,
        'metadados.ultimo_arquivo_origem': 'Passageiros_Mensal.html',
      });
    });

    test(r'$inc soma 1 à versão a cada gravação', () {
      final atualizacao = montarAtualizacao(
        _documento({'data': '2026-08-01'}),
        agora: agora,
        arquivoOrigem: 'a.html',
      );

      expect(atualizacao[r'$inc'], {'metadados.versao': 1});
    });

    test('o instante é sempre convertido para UTC', () {
      final local = DateTime.parse('2026-11-27T09:30:15.250-03:00');

      final atualizacao = montarAtualizacao(
        _documento({'data': '2026-08-01'}),
        agora: local,
        arquivoOrigem: 'a.html',
      );

      final definidos = atualizacao[r'$set'] as Map<String, Object?>;
      expect(definidos['metadados.atualizado_em'], '2026-11-27T12:30:15.250Z');
    });
  });
}
