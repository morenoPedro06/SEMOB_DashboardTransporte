import 'package:flutter/foundation.dart';

import '../../../application/services/semob_sync_application_service.dart';
import '../../../core/design/month_label.dart';
import '../../../domain/entities/semob_entities.dart';

/// O que está sendo comparado entre os dois meses.
enum CompareMetric {
  passageiros('Passageiros (total)'),
  pagantes('Passageiros pagantes'),
  gratuidade('Gratuidades'),
  viagens('Viagens realizadas'),
  km('Quilometragem total');

  const CompareMetric(this.label);
  final String label;

  double valueOf(DailyConsolidatedRecord r) => switch (this) {
        passageiros => r.passageiros.total.toDouble(),
        pagantes => r.passageiros.pagantesTotal.toDouble(),
        gratuidade => r.passageiros.naoPagantes.toDouble(),
        viagens => r.viagens.realizadas.toDouble(),
        km => r.quilometragem.total,
      };
}

enum CompareChartKind {
  barras('Barras'),
  linhas('Linhas');

  const CompareChartKind(this.label);
  final String label;
}

/// ViewModel da tela de comparação: escolhe dois meses já importados e uma
/// métrica, e entrega as séries por dia do mês. Só lê do
/// [SemobSyncApplicationService]; não calcula nada que a View precise saber.
final class ComparacaoController extends ChangeNotifier {
  ComparacaoController({required this.service}) {
    service.addListener(_onServiceChanged);
    _refreshMonths();
  }

  final SemobSyncApplicationService service;

  List<String> _months = const [];
  List<String> _metricMonths = const [];
  String? _monthA;
  String? _monthB;
  CompareMetric _metric = CompareMetric.passageiros;
  CompareChartKind _chart = CompareChartKind.barras;

  /// Meses oferecidos nos seletores: os que têm dados do indicador atual.
  /// Se o indicador tem dados em menos de dois meses, mostra todos os meses
  /// importados (e o painel explica a falta de dados).
  List<String> get monthOptions =>
      _metricMonths.length >= 2 ? _metricMonths : _months;

  /// O indicador atual tem dados em pelo menos dois meses.
  bool get metricHasData => _metricMonths.length >= 2;

  bool get monthAHasData => totalA > 0;
  bool get monthBHasData => totalB > 0;
  String? get monthA => _monthA;
  String? get monthB => _monthB;
  CompareMetric get metric => _metric;
  CompareChartKind get chart => _chart;

  /// Comparar exige pelo menos dois meses com dados.
  bool get hasEnoughData => _months.length >= 2;

  String get labelA => monthLabelPtBr(_monthA ?? '');
  String get labelB => monthLabelPtBr(_monthB ?? '');

  Map<int, double> get seriesA => _series(_monthA);
  Map<int, double> get seriesB => _series(_monthB);

  double get totalA => seriesA.values.fold(0, (a, b) => a + b);
  double get totalB => seriesB.values.fold(0, (a, b) => a + b);

  int get daysA => seriesA.length;
  int get daysB => seriesB.length;

  /// Média por dia com dado. É a base justa da comparação quando os meses
  /// cobrem quantidades de dias diferentes (ex.: mês fechado × quinzena).
  double get averageA => daysA > 0 ? totalA / daysA : 0;
  double get averageB => daysB > 0 ? totalB / daysB : 0;

  /// Os dois meses cobrem quantidades de dias diferentes.
  bool get periodsDiffer => daysA != daysB;

  String get periodA => _period(seriesA);
  String get periodB => _period(seriesB);

  static String _period(Map<int, double> s) {
    if (s.isEmpty) return 'sem dados';
    final days = s.keys.toList()..sort();
    final range = days.first == days.last
        ? 'dia ${days.first}'
        : 'dias ${days.first} a ${days.last}';
    return '$range (${days.length} ${days.length == 1 ? 'dia' : 'dias'} com dados)';
  }

  /// Variação de B em relação a A, em %. Nulo se A não tem dados.
  /// Variação da MÉDIA DIÁRIA de B sobre A. Só existe quando os dois meses
  /// têm dados: sem isso, "−100%" seria apenas um mês vazio.
  double? get variation => averageA > 0 && averageB > 0
      ? ((averageB - averageA) / averageA) * 100
      : null;

  void setMetric(CompareMetric value) => _update(() {
        _metric = value;
        _refreshMonths();
      });
  void setChart(CompareChartKind value) => _update(() => _chart = value);
  void setMonthA(String value) => _update(() => _monthA = value);
  void setMonthB(String value) => _update(() => _monthB = value);

  /// CSV (separador `;`, decimal com ponto) do que está no gráfico.
  String toCsv() {
    final a = seriesA;
    final b = seriesB;
    final days = {...a.keys, ...b.keys}.toList()..sort();
    final buffer = StringBuffer('dia;$labelA;$labelB\n');
    for (final d in days) {
      buffer.writeln('$d;${a[d] ?? ''};${b[d] ?? ''}');
    }
    return buffer.toString();
  }

  String get csvFileName {
    String slug(String? m) => (m ?? '').replaceAll('-', '');
    return 'comparativo_${_metric.name}_${slug(_monthA)}_x_${slug(_monthB)}.csv';
  }

  Map<int, double> _series(String? month) {
    if (month == null) return const {};
    final result = <int, double>{};
    for (final r in service.allDailyRecords) {
      if (r.anoMes != month) continue;
      final value = _metric.valueOf(r);
      final day = int.tryParse(r.dataIso.substring(8, 10));
      if (day != null && value > 0) result[day] = value;
    }
    return result;
  }

  void _update(void Function() change) {
    change();
    notifyListeners();
  }

  void _onServiceChanged() {
    _refreshMonths();
    notifyListeners();
  }

  /// Meses com algum dado (qualquer indicador) e meses com dado do
  /// indicador atual, em ordem.
  void _refreshMonths() {
    final any = <String>{};
    final withMetric = <String>{};
    for (final r in service.allDailyRecords) {
      if (r.passageiros.total > 0 ||
          r.viagens.realizadas > 0 ||
          r.quilometragem.total > 0) {
        any.add(r.anoMes);
      }
      if (_metric.valueOf(r) > 0) withMetric.add(r.anoMes);
    }
    _months = any.toList()..sort();
    _metricMonths = withMetric.toList()..sort();

    final options = monthOptions;
    if (options.length < 2) {
      _monthA = options.isEmpty ? null : options.first;
      _monthB = _monthA;
      return;
    }
    if (!options.contains(_monthA) || !options.contains(_monthB)) {
      _monthA = options[options.length - 2];
      _monthB = options.last;
    }
  }

  @override
  void dispose() {
    service.removeListener(_onServiceChanged);
    super.dispose();
  }
}
