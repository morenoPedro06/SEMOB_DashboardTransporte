import 'package:flutter/foundation.dart';
import '../../../core/design/app_toast.dart';
import '../../../application/services/semob_sync_application_service.dart';
import '../../../domain/entities/semob_entities.dart';
import '../domain/dashboard_summary.dart';

/// Os dois jeitos de olhar para "Demanda e desempenho por linha" no painel
/// principal — o usuário escolhe qual quer ver através de um toggle; os
/// dados por trás são os mesmos, só a apresentação muda.
enum DashboardFocus { grafico, porLinha }

/// ViewModel da tela de dashboard. Não busca dados, não fala com o
/// repositório — só adapta o SemobSyncApplicationService (que já faz tudo
/// isso) para os tipos que a View consome, e guarda o único estado que é
/// de fato da TELA: o filtro "excluir finais de semana" (RF08) e o foco
/// de visualização do painel (gráfico vs. por linha).
final class DashboardController extends ChangeNotifier {
  DashboardController({required this.service}) {
    service.addListener(notifyListeners);
  }

  final SemobSyncApplicationService service;

  bool _excludeWeekends = false;
  bool get excludeWeekends => _excludeWeekends;

  void setExcludeWeekends(bool value) {
    if (_excludeWeekends == value) return;
    _excludeWeekends = value;
    notifyListeners();
  }

  DashboardFocus _focus = DashboardFocus.grafico;
  DashboardFocus get focus => _focus;

  void setFocus(DashboardFocus value) {
    if (_focus == value) return;
    _focus = value;
    notifyListeners();
  }

  List<DailyConsolidatedRecord> get _records {
    // Dias sem nenhum dado (registros vazios) não entram em KPIs nem gráfico.
    final records =
        service.filteredDailyRecords.where(_hasData).toList();
    if (!_excludeWeekends) return records;
    return records
        .where((r) => r.diaSemana != 'Sáb' && r.diaSemana != 'Dom')
        .toList();
  }

  DashboardSummary get summary {
    final kpis = service.computeAggregatedKpis(_records);
    return DashboardSummary.fromKpis(
      kpis,
      variacaoPassageirosPercentual: _variacaoPassageiros(),
    );
  }

  /// Série de demanda: só dias com passageiros. Dias que têm apenas viagens
  /// ou km (sem relatório de passageiros) virariam um "0" enganoso no gráfico.
  List<DemandPoint> get demand => _records
      .where((r) => r.passageiros.total > 0)
      .map(DemandPoint.fromRecord)
      .toList();

  List<LineSummaryItem> get lines =>
      service.filteredLineRecords.map(LineSummaryItem.fromRecord).toList();

  bool get isSyncing => service.isSyncing;
  String get syncStatusMessage => service.lastSyncStatusMessage;
  Future<void> sync() => service.synchronizeDeltas();

  /// Sincroniza e avisa o resultado por toast.
  Future<void> syncWithFeedback() async {
    await service.synchronizeDeltas();
    if (service.isOnlineWithDesktop) {
      AppToast.show(service.lastSyncStatusMessage, kind: ToastKind.success);
    } else {
      AppToast.show(
        'Sem conexão com o servidor. Exibindo os dados salvos.',
        kind: ToastKind.error,
      );
    }
  }

  static bool _hasData(DailyConsolidatedRecord r) =>
      r.passageiros.total > 0 ||
      r.viagens.programadas > 0 ||
      r.quilometragem.total > 0;

  /// RF12 — compara o total de passageiros entre os dois meses já
  /// carregados. Retorna null (não "0%") quando só há um mês disponível:
  /// a diferença entre "sem comparação" e "variação zero" importa.
  double? _variacaoPassageiros() {
    final jul = service.julyRecords;
    final set = service.septemberRecords;
    if (jul.isEmpty || set.isEmpty) return null;
    final julTotal = service.computeAggregatedKpis(jul)['totalPassageiros'] as int;
    final setTotal = service.computeAggregatedKpis(set)['totalPassageiros'] as int;
    if (julTotal == 0 || setTotal == 0) return null;
    return ((setTotal - julTotal) / julTotal) * 100.0;
  }

  @override
  void dispose() {
    service.removeListener(notifyListeners);
    super.dispose();
  }
}
