import 'package:semob_etl_api/src/dominio/situacao_viagem.dart';
import 'package:test/test.dart';

void main() {
  group('SituacaoViagem.porNomeDeArquivo', () {
    final casos = <(String, SituacaoViagem?)>[
      ('Mensal_Viag_NRealiz_202608.html', SituacaoViagem.naoRealizada),
      ('Mensal_Viag_Ninic_202608.html', SituacaoViagem.naoIniciada),
      ('Mensal_Viag_NTerm_202608.html', SituacaoViagem.naoTerminada),
      ('mensal_viag_nterm_202608.HTML', SituacaoViagem.naoTerminada),
      ('Mensal_Viagens_202608.html', null),
      ('Mensal_FCV_202608.html', null),
      ('', null),
    ];

    for (final (nome, esperada) in casos) {
      test('"$nome" resulta em $esperada', () {
        expect(SituacaoViagem.porNomeDeArquivo(nome), esperada);
      });
    }
  });
}