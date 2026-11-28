import 'dart:convert';
import 'dart:io';

import 'package:semob_etl_api/src/dominio/relatorio_invalido_exception.dart';
import 'package:semob_etl_api/src/dominio/tabela_bruta.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_html_smart_report.dart';
import 'package:test/test.dart';

List<int> _fixture(String nome) =>
    File('test/fixtures/$nome').readAsBytesSync();

List<TabelaBruta> _ler(List<int> bytes) => LeitorHtmlSmartReport().ler(bytes);

String _linha(List<String> celulas) =>
    '<tr>${celulas.map((c) => '<td>$c</td>').join()}</tr>';

String _tabela({
  required List<String> cabecalhos,
  List<List<String>> linhas = const [],
}) {
  final ths = cabecalhos.map((c) => '<th>$c</th>').join();
  final trs = linhas.map(_linha).join();
  return "<table class='data'>$ths$trs</table>";
}

List<int> _html(String corpo) =>
    latin1.encode('<html><body>$corpo</body></html>');

const _metadados = "<table class='data'><tr>"
    "<th><a href='http://x'>SmartDataSource.com.br</a></th><th>Horário</th>"
    '</tr><tr><td>Gerado por Smart Report</td><td>04-Set 08:01</td></tr>'
    '</table>';

Matcher _lancaComCodigo(CodigoErroRelatorio codigo) => throwsA(
      isA<RelatorioInvalidoException>().having((e) => e.codigo, 'codigo', codigo),
    );

void main() {
  group('relatório real: Mensal_FCV_202608.html', () {
    late TabelaBruta tabela;

    setUpAll(() {
      tabela = _ler(_fixture('Mensal_FCV_202608.html')).single;
    });

    test('lê os 9 cabeçalhos na ordem do relatório', () {
      expect(tabela.cabecalhos, [
        'Data', 'manha_p', 'manha_r', 'tarde_p', 'tarde_r',
        'noite_p', 'noite_r', 'programadas', 'realizadas',
      ]);
    });

    test('lê 32 linhas (31 dias + totais) sem inconsistências', () {
      expect(tabela.linhas, hasLength(32));
      expect(tabela.inconsistencias, isEmpty);
    });

    test('primeira linha é o dia 01/08/2026', () {
      expect(tabela.linhas.first, [
        '01/08/2026', '372', '372', '303', '303', '249', '249', '924', '924',
      ]);
    });

    test('última linha é a de totais, com a primeira célula vazia', () {
      expect(tabela.linhas.last, [
        '', '13604', '13580', '11933', '11906', '9513', '9508', '35050', '34994',
      ]);
    });

    test('nada da tabela de metadados entra nos dados', () {
      final celulas = tabela.linhas.expand((linha) => linha);

      expect(celulas.any((c) => c.contains('Smart Report')), isFalse);
    });
  });

  group('relatório real: Passageiros_Mensal.html', () {
    late List<TabelaBruta> tabelas;

    setUpAll(() {
      tabelas = _ler(_fixture('Passageiros_Mensal.html'));
    });

    test('ignora a tabela de metadados e devolve só a de dados', () {
      expect(tabelas, hasLength(1));
    });

    test('decodifica os acentos dos cabeçalhos', () {
      expect(tabelas.single.cabecalhos, [
        'Mês', 'Dia', 'Catraca', 'Antecipados', 'Não Pagantes',
        'Total Passageiros',
      ]);
    });

    test('lê 32 linhas e remove espaços das células numéricas', () {
      final tabela = tabelas.single;

      expect(tabela.linhas, hasLength(32));
      expect(tabela.linhas.last, [
        '2026-08', 'Total Mês', '228.430', '59.948', '761.870', '1.050.248',
      ]);
    });
  });

  group('relatório real: Saldos_Mensal.html (duas tabelas de dados)', () {
    late List<TabelaBruta> tabelas;

    setUpAll(() {
      tabelas = _ler(_fixture('Saldos_Mensal.html'));
    });

    test('devolve as duas tabelas, na ordem do arquivo', () {
      expect(tabelas, hasLength(2));
    });

    test('primeira tabela: saldo dos cartões', () {
      final tabela = tabelas.first;

      expect(tabela.cabecalhos, [
        'Mês', 'Dia', 'Série', 'Créditos transferidospara cartões',
        'Saldo Final',
      ]);
      expect(tabela.linhas, hasLength(27));
      expect(tabela.linhas.first, [
        '2026-08', '02', '1', '4.805,00', '20.434.667,35',
      ]);
      expect(tabela.linhas.last, ['2026-09', 'Total Mês', '', '11.970,00', '']);
      expect(tabela.inconsistencias, isEmpty);
    });

    test('segunda tabela: venda contra crédito', () {
      final tabela = tabelas.last;

      expect(tabela.cabecalhos, [
        'Mês', 'Dia', 'Total Vendas', 'Total Utilização', 'Crédito Circulante',
      ]);
      expect(tabela.linhas, hasLength(34));
      expect(tabela.linhas.first, [
        '2026-08', '01', '0,00', '3.380,00', '-3.380,00',
      ]);
      expect(tabela.linhas.last, [
        '2026-09', 'Total Mês', '12.848,33', '0,00', '12.848,33',
      ]);
      expect(tabela.inconsistencias, isEmpty);
    });
  });

  group('estrutura do arquivo', () {
    test('sem tabela de dados lança semTabelaDeDados', () {
      final bytes = latin1.encode("<html><table class='info'></table></html>");

      expect(
        () => _ler(bytes),
        _lancaComCodigo(CodigoErroRelatorio.semTabelaDeDados),
      );
    });

    test('só a tabela de metadados lança semTabelaDeDados', () {
      expect(
        () => _ler(_html(_metadados)),
        _lancaComCodigo(CodigoErroRelatorio.semTabelaDeDados),
      );
    });

    test('bytes vazios lançam semTabelaDeDados', () {
      expect(
        () => _ler(const []),
        _lancaComCodigo(CodigoErroRelatorio.semTabelaDeDados),
      );
    });

    test('tabela sem cabeçalhos lança semCabecalhos', () {
      final bytes = latin1.encode(
        "<table class='data'><tr><td>1</td></tr></table>",
      );

      expect(
        () => _ler(bytes),
        _lancaComCodigo(CodigoErroRelatorio.semCabecalhos),
      );
    });

    test('só cabeçalhos: mantém os cabeçalhos e não tem linhas', () {
      final tabela = _ler(_html(_tabela(cabecalhos: ['A', 'B']))).single;

      expect(tabela.cabecalhos, ['A', 'B']);
      expect(tabela.linhas, isEmpty);
      expect(tabela.inconsistencias, isEmpty);
    });

    test('cabeçalhos dentro de um tr também são lidos', () {
      final bytes = latin1.encode(
        "<table class='data'><tr><th>A</th><th>B</th></tr>"
        '${_linha(['1', '2'])}</table>',
      );

      final tabela = _ler(bytes).single;

      expect(tabela.cabecalhos, ['A', 'B']);
      expect(tabela.linhas, [
        ['1', '2'],
      ]);
    });

    test('ignora os metadados e devolve só a tabela de dados', () {
      final tabelas = _ler(
        _html(_metadados + _tabela(cabecalhos: ['A'], linhas: [['1']])),
      );

      expect(tabelas, hasLength(1));
      expect(tabelas.single.cabecalhos, ['A']);
    });

    test('várias tabelas de dados são devolvidas na ordem do arquivo', () {
      final tabelas = _ler(
        _html(_tabela(cabecalhos: ['A']) + _tabela(cabecalhos: ['B'])),
      );

      expect(tabelas.map((t) => t.cabecalhos), [
        ['A'],
        ['B'],
      ]);
    });

    test('tag interna e &nbsp; na célula resultam em texto limpo', () {
      final bytes = latin1.encode(
        "<table class='data'><th>A</th>"
        '<tr><td><b>12</b>&nbsp;</td></tr></table>',
      );

      expect(_ler(bytes).single.linhas, [
        ['12'],
      ]);
    });
  });

  group('inconsistências de linha e limite', () {
    // 10 linhas; as `invalidas` primeiras têm 1 célula em vez de 2.
    List<int> relatorioComInvalidas(int invalidas) => _html(
          _tabela(
            cabecalhos: ['A', 'B'],
            linhas: List.generate(
              10,
              (i) => i < invalidas ? ['x'] : ['$i', 'v'],
            ),
          ),
        );

    test('abaixo do limite: lê as válidas e reporta a inconsistência', () {
      final bytes = _html(
        _tabela(
          cabecalhos: ['A', 'B'],
          linhas: List.generate(
            10,
            (i) => i == 3 ? ['x'] : ['${i + 1}', 'v'],
          ),
        ),
      );

      final tabela = _ler(bytes).single;

      expect(tabela.linhas, hasLength(9));
      final inconsistencia = tabela.inconsistencias.single;
      expect(inconsistencia.numeroDaLinha, 4);
      expect(inconsistencia.primeiraCelula, 'x');
      expect(inconsistencia.celulasEsperadas, 2);
      expect(inconsistencia.celulasEncontradas, 1);
    });

    test('exatamente 30% de rejeitadas ainda é aceito', () {
      final tabela = _ler(relatorioComInvalidas(3)).single;

      expect(tabela.linhas, hasLength(7));
      expect(tabela.inconsistencias, hasLength(3));
    });

    test('acima de 30% lança inconsistenciasAcimaDoLimite', () {
      expect(
        () => _ler(relatorioComInvalidas(4)),
        _lancaComCodigo(CodigoErroRelatorio.inconsistenciasAcimaDoLimite),
      );
    });

    test('o limite é configurável', () {
      expect(
        () => LeitorHtmlSmartReport(limiteDeInconsistencias: 0)
            .ler(relatorioComInvalidas(1)),
        _lancaComCodigo(CodigoErroRelatorio.inconsistenciasAcimaDoLimite),
      );
    });

    test('o limite vale por tabela: uma tabela ruim recusa o arquivo', () {
      final tabelaBoa = _tabela(cabecalhos: ['A'], linhas: [['1'], ['2']]);
      final tabelaRuim = _tabela(
        cabecalhos: ['A', 'B'],
        linhas: [['x'], ['y'], ['1', '2']],
      );

      expect(
        () => _ler(_html(tabelaBoa + tabelaRuim)),
        _lancaComCodigo(CodigoErroRelatorio.inconsistenciasAcimaDoLimite),
      );
    });
  });
}