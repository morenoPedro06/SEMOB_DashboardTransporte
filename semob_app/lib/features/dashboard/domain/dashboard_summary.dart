/// Objetos de visualização derivados do domínio real (semob_entities.dart +
/// computeAggregatedKpis). Mantêm a View desacoplada do Map <String, dynamic>
/// que a camada de aplicação expõe — só este arquivo conhece as chaves.
library;

import '../../../domain/entities/semob_entities.dart';

final class DashboardSummary {
  const DashboardSummary({
    required this.totalPassageiros,
    required this.pagantesCatraca,
    required this.antecipados,
    required this.gratuidades,
    required this.taxaGratuidadePercentual,
    this.fcvPercentual,
    required this.kmProdutivo,
    required this.kmImprodutivo,
    this.pctKmImprodutivo,
    this.ipk,
    required this.frotaMax,
    required this.picoSimultaneo,
    this.variacaoPassageirosPercentual,
  });

  /// [kpis] é exatamente o retorno de
  /// SemobSyncApplicationService.computeAggregatedKpis — nenhum campo aqui
  /// existe fora do que esse método já calcula.
  factory DashboardSummary.fromKpis(
    Map<String, dynamic> kpis, {
    double? variacaoPassageirosPercentual,
  }) {
    return DashboardSummary(
      totalPassageiros: kpis['totalPassageiros'] as int,
      pagantesCatraca: kpis['pagantesCatraca'] as int,
      antecipados: kpis['antecipados'] as int,
      gratuidades: kpis['gratuidades'] as int,
      taxaGratuidadePercentual: kpis['taxaGratuidade'] as double,
      // Sem viagens/km importados o indicador é "sem dados" (null), não 0%.
      fcvPercentual: (kpis['viagensProgramadas'] as int) > 0
          ? kpis['fcvPercentual'] as double
          : null,
      kmProdutivo: kpis['kmProdutivo'] as double,
      kmImprodutivo: kpis['kmImprodutivo'] as double,
      pctKmImprodutivo: (kpis['kmProdutivo'] as double) > 0
          ? kpis['pctKmImprodutivo'] as double
          : null,
      ipk: (kpis['kmProdutivo'] as double) > 0 && (kpis['totalPassageiros'] as int) > 0
          ? kpis['ipk'] as double
          : null,
      frotaMax: kpis['frotaMax'] as int,
      picoSimultaneo: kpis['picoSimultaneo'] as int,
      variacaoPassageirosPercentual: variacaoPassageirosPercentual,
    );
  }

  final int totalPassageiros;
  final int pagantesCatraca;
  final int antecipados;
  final int gratuidades;
  final double taxaGratuidadePercentual;
  /// Nulos = ainda não há dados importados para o indicador.
  final double? fcvPercentual;
  final double kmProdutivo;
  final double kmImprodutivo;
  final double? pctKmImprodutivo;
  final double? ipk;
  final int frotaMax;
  final int picoSimultaneo;

  /// Nulo quando só há um mês carregado — sem base real de comparação
  /// (não inventamos "0%" nesse caso, a View trata o null).
  final double? variacaoPassageirosPercentual;

  int get totalPagantes => pagantesCatraca + antecipados;
}

/// Um ponto da série de demanda diária (RF07), mapeado 1:1 de um registro
/// real — nenhum valor é estimado.
final class DemandPoint {
  const DemandPoint({
    required this.label,
    required this.total,
    required this.pagantes,
    required this.gratuidade,
  });

  factory DemandPoint.fromRecord(DailyConsolidatedRecord r) => DemandPoint(
        label: r.diaSemana,
        total: r.passageiros.total.toDouble(),
        pagantes: r.passageiros.pagantesTotal.toDouble(),
        gratuidade: r.passageiros.naoPagantes.toDouble(),
      );

  final String label;
  final double total;
  final double pagantes;
  final double gratuidade;
}

/// Item da lista "por linha" (RF03). Só km e viagens — passageiros por
/// linha não existe em BusLineOperationRecord, então não aparece aqui.
final class LineSummaryItem {
  const LineSummaryItem({
    required this.nomeLinha,
    required this.kmTotal,
    required this.viagensTotal,
  });

  factory LineSummaryItem.fromRecord(BusLineOperationRecord r) =>
      LineSummaryItem(
        nomeLinha: r.nomeLinha,
        kmTotal: r.kmTotal,
        viagensTotal: r.viagensTotal,
      );

  final String nomeLinha;
  final double kmTotal;
  final int viagensTotal;
}
