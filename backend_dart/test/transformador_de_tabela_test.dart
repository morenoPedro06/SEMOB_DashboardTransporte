import 'package:semob_etl_api/src/dominio/documento_para_gravar.dart';
import 'package:semob_etl_api/src/dominio/relatorio_invalido_exception.dart';
import 'package:semob_etl_api/src/dominio/tabela_bruta.dart';
import 'package:semob_etl_api/src/dominio/tipo_relatorio.dart';
import 'package:semob_etl_api/src/dominio/transformador_de_tabela.dart';
import 'package:test/test.dart';

const transformador = TransformadorDeTabela();

TabelaBruta _tabela(
  List<String> cabecalhos,
  List<List<String>> linhas, {
  List<InconsistenciaDeLinha> inconsistencias = const [],
}) =>
    TabelaBruta(
      cabecalhos: cabecalhos,
      linhas: linhas,
      inconsistencias: inconsistencias,
    );

Matcher _lancaComCodigo(CodigoErroRelatorio codigo) => throwsA(
      isA<RelatorioInvalidoException>().having((e) => e.codigo, 'codigo', codigo),
    );

const _cabecalhosResumoGeral = [
  'Data', 'diaSem', 'nrVeiculos', 'nrMaxVeicFx', 'nrViagensProgr',
  'nrViagensRealiz', 'Dif Viagens', 'kmProd', 'kmImprod', 'kmTotal',
];

List<String> _linhaResumoGeral(int dia, {String kmProd = '1.803,2'}) => [
      '${dia.toString().padLeft(2, '0')}/08/2026',
      'SAB', '50', '30', '900', '880', '20', kmProd, '200,5', '2.003,7',
    ];

void main() {
  group('resumo geral', () {
    test('gera o consolidado do dia com valores limpos', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoGeral,
        _tabela(_cabecalhosResumoGeral, [_linhaResumoGeral(1)]),
      );

      final documento = resultado.documentos.single;
      expect(documento.colecao, Colecao.consolidadoDiario);
      expect(documento.id, '2026-08-01');
      expect(documento.campos, {
        'data': '2026-08-01',
        'dia_semana': 'SAB',
        'frota': {'veiculos_total': 50, 'max_veiculos_faixa': 30},
        'viagens': {'programadas': 900, 'realizadas': 880, 'diferenca': 20},
        'quilometragem': {
          'produtiva': 1803.2,
          'improdutiva': 200.5,
          'total': 2003.7,
        },
      });
    });

    test('ignora o rodapé "Total Geral"', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoGeral,
        _tabela(_cabecalhosResumoGeral, [
          _linhaResumoGeral(1),
          ['Total Geral', '', '', '', '', '', '', '', '', ''],
        ]),
      );

      expect(resultado.documentos, hasLength(1));
      expect(resultado.rejeitadas, isEmpty);
    });
  });

  group('FCV', () {
    test('separa viagens por período do dia', () {
      final resultado = transformador.transformar(
        TipoRelatorio.fcv,
        _tabela(
          [
            'Data', 'manha_p', 'manha_r', 'tarde_p', 'tarde_r', 'noite_p',
            'noite_r', 'programadas', 'realizadas',
          ],
          [
            ['01/08/2026', '372', '370', '303', '303', '249', '249', '924', '922'],
            ['', '372', '370', '303', '303', '249', '249', '924', '922'],
          ],
        ),
      );

      final documento = resultado.documentos.single;
      expect(documento.id, '2026-08-01');
      expect(documento.campos, {
        'data': '2026-08-01',
        'viagens': {
          'programadas': 924,
          'realizadas': 922,
          'fcv_periodos': {
            'manha': {'programadas': 372, 'realizadas': 370},
            'tarde': {'programadas': 303, 'realizadas': 303},
            'noite': {'programadas': 249, 'realizadas': 249},
          },
        },
      });
    });
  });

  group('passageiros', () {
    final cabecalhos = [
      'Mês', 'Dia', 'Catraca', 'Antecipados', 'Não Pagantes',
      'Total Passageiros',
    ];

    test('monta a data a partir de mês e dia e ignora "Total Mês"', () {
      final resultado = transformador.transformar(
        TipoRelatorio.passageiros,
        _tabela(cabecalhos, [
          ['2026-08', '01', '1.000', '200', '50', '1.250'],
          ['2026-08', 'Total Mês', '1.000', '200', '50', '1.250'],
        ]),
      );

      final documento = resultado.documentos.single;
      expect(documento.id, '2026-08-01');
      expect(documento.campos, {
        'data': '2026-08-01',
        'passageiros': {
          'catraca': 1000,
          'antecipados': 200,
          'nao_pagantes': 50,
          'total': 1250,
        },
      });
    });
  });

  group('resumo por faixa horária', () {
    test('agrupa as faixas de cada dia em um único documento', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoFaixaHr,
        _tabela(['Data', 'Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens'], [
          ['01/08/2026', '4hs', '10', '20'],
          ['01/08/2026', '5hs', '12', '25'],
          ['02/08/2026', '4hs', '11', '21'],
        ]),
      );

      expect(resultado.documentos, hasLength(2));
      expect(resultado.documentos.first.id, '2026-08-01');
      expect(resultado.documentos.first.campos, {
        'data': '2026-08-01',
        'resumo_faixas_horarias': [
          {'hora': 4, 'faixa_label': '4hs', 'veiculos': 10, 'viagens': 20},
          {'hora': 5, 'faixa_label': '5hs', 'veiculos': 12, 'viagens': 25},
        ],
      });
    });
  });

  group('resumo por linha', () {
    test('usa a linha com dois dígitos na chave do documento', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoLinhas,
        _tabela(['Data', 'Linha', 'kmTotal', 'nrViagens'], [
          ['01/08/2026', '1', '120,5', '30'],
        ]),
      );

      final documento = resultado.documentos.single;
      expect(documento.colecao, Colecao.operacaoLinhas);
      expect(documento.id, '2026-08-01_L01');
      expect(documento.campos, {
        'data': '2026-08-01',
        'linha': '01',
        'km_total': 120.5,
        'viagens_total': 30,
      });
    });

    test('linha sem código é rejeitada, não descartada em silêncio', () {
      final linhas = [
        for (var dia = 1; dia <= 9; dia++)
          ['0$dia/08/2026', '1', '10,0', '5'],
        ['10/08/2026', '', '10,0', '5'],
      ];

      final resultado = transformador.transformar(
        TipoRelatorio.resumoLinhas,
        _tabela(['Data', 'Linha', 'kmTotal', 'nrViagens'], linhas),
      );

      expect(resultado.documentos, hasLength(9));
      expect(resultado.rejeitadas.single.primeiraCelula, '10/08/2026');
      expect(resultado.rejeitadas.single.motivo, contains('Linha'));
    });
  });

  group('partidas por faixa horária', () {
    test('agrupa por dia e linha e converte as partidas em inteiros', () {
      final resultado = transformador.transformar(
        TipoRelatorio.partidasFaixaHr,
        _tabela(
          ['Data', 'Linha', 'Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens', 'Partidas'],
          [
            ['01/08/2026', '1', '4hs', '2', '4', '35 > 55'],
            ['01/08/2026', '1', '5hs', '3', '6', '10 > 40'],
            ['01/08/2026', '2', '4hs', '1', '2', ''],
          ],
        ),
      );

      expect(resultado.documentos.map((d) => d.id), [
        '2026-08-01_L01',
        '2026-08-01_L02',
      ]);
      expect(resultado.documentos.first.campos, {
        'data': '2026-08-01',
        'linha': '01',
        'faixas_horarias': [
          {
            'hora': 4,
            'faixa_label': '4hs',
            'veiculos': 2,
            'viagens': 4,
            'partidas_minutos': [35, 55],
          },
          {
            'hora': 5,
            'faixa_label': '5hs',
            'veiculos': 3,
            'viagens': 6,
            'partidas_minutos': [10, 40],
          },
        ],
      });
    });
  });

  group('validação da tabela', () {
    test('coluna exigida ausente lança colunasAusentes', () {
      expect(
        () => transformador.transformar(
          TipoRelatorio.fcv,
          _tabela(['Data'], [
            ['01/08/2026'],
          ]),
        ),
        _lancaComCodigo(CodigoErroRelatorio.colunasAusentes),
      );
    });

    test('tipo sem transformação lança ArgumentError', () {
      expect(
        () => transformador.transformar(
          TipoRelatorio.saldoCartoes,
          _tabela(['Mês'], []),
        ),
        throwsArgumentError,
      );
    });

    test('suporta só os tipos que o dashboard consome', () {
      expect(transformador.suporta(TipoRelatorio.fcv), isTrue);
      expect(transformador.suporta(TipoRelatorio.viagensRealizadas), isFalse);
      expect(transformador.suporta(TipoRelatorio.naoClassificado), isFalse);
    });

    test('repassa as inconsistências de estrutura do leitor', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoGeral,
        _tabela(
          _cabecalhosResumoGeral,
          [for (var dia = 1; dia <= 10; dia++) _linhaResumoGeral(dia)],
          inconsistencias: const [
            InconsistenciaDeLinha(
              numeroDaLinha: 4,
              primeiraCelula: 'x',
              celulasEsperadas: 10,
              celulasEncontradas: 3,
            ),
          ],
        ),
      );

      expect(resultado.documentos, hasLength(10));
      expect(resultado.rejeitadas.single.primeiraCelula, 'x');
      expect(resultado.rejeitadas.single.motivo, contains('esperadas 10'));
    });
  });

  group('valores inválidos e limite', () {
    TabelaBruta tabelaCom(int invalidas) => _tabela(
          _cabecalhosResumoGeral,
          [
            for (var dia = 1; dia <= 10; dia++)
              _linhaResumoGeral(dia, kmProd: dia <= invalidas ? 'abc' : '1.803,2'),
          ],
        );

    test('linha com valor inválido é rejeitada com coluna e valor', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoGeral,
        tabelaCom(1),
      );

      expect(resultado.documentos, hasLength(9));
      final rejeitada = resultado.rejeitadas.single;
      expect(rejeitada.primeiraCelula, '01/08/2026');
      expect(rejeitada.motivo, allOf(contains('kmProd'), contains('abc')));
    });

    test('exatamente 30% de linhas inválidas ainda é aceito', () {
      final resultado = transformador.transformar(
        TipoRelatorio.resumoGeral,
        tabelaCom(3),
      );

      expect(resultado.documentos, hasLength(7));
      expect(resultado.rejeitadas, hasLength(3));
    });

    test('acima de 30% lança inconsistenciasAcimaDoLimite', () {
      expect(
        () => transformador.transformar(TipoRelatorio.resumoGeral, tabelaCom(4)),
        _lancaComCodigo(CodigoErroRelatorio.inconsistenciasAcimaDoLimite),
      );
    });
  });
}
