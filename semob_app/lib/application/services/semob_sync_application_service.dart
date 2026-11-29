import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../domain/entities/semob_entities.dart';
import '../../domain/repos/i_semob_repository.dart';

/// Camada de Aplicação (DDD Application Service / State Notifier):
/// Orquestra a sincronização de Deltas da SEMOB, gerencia o modo de operação
/// (Desktop Local vs. Mobile Espelho Offline-First) e consolida os indicadores
/// para os gráficos e tabelas da UI.
class SemobSyncApplicationService extends ChangeNotifier {
  final ISemobAnalyticsRepository repository;

  AppExecutionMode _executionMode;
  String _selectedMonth = 'ALL'; // 'ALL' por padrão: não há seletor de mês visível no dashboard hoje
  String _selectedLineCode = '01';
  bool _isSyncing = false;
  bool _isOnlineWithDesktop = false;
  String _lastSyncStatusMessage = 'Cache Offline-First SEMOB Ativo';
  int _lastSyncEpochMs = 0;

  List<DailyConsolidatedRecord> _allDailyRecords = [];
  List<BusLineOperationRecord> _allLineRecords = [];
  StreamSubscription<Map<String, dynamic>>? _wsSubscription;

  SemobSyncApplicationService({
    required this.repository,
    AppExecutionMode initialMode = AppExecutionMode.desktopLocal,
  }) : _executionMode = initialMode;

  // Getters de Estado
  AppExecutionMode get executionMode => _executionMode;
  String get selectedMonth => _selectedMonth;
  String get selectedLineCode => _selectedLineCode;
  bool get isSyncing => _isSyncing;
  bool get isOnlineWithDesktop => _isOnlineWithDesktop;
  String get lastSyncStatusMessage => _lastSyncStatusMessage;
  int get lastSyncEpochMs => _lastSyncEpochMs;

  List<DailyConsolidatedRecord> get allDailyRecords => _allDailyRecords;

  /// Registros filtrados pelo período selecionado no cabeçalho (Jul/2026, Set/2026 ou Ambos)
  List<DailyConsolidatedRecord> get filteredDailyRecords {
    if (_selectedMonth == 'ALL') return _allDailyRecords;
    return _allDailyRecords.where((r) => r.anoMes == _selectedMonth).toList();
  }

  List<DailyConsolidatedRecord> get septemberRecords =>
      _allDailyRecords.where((r) => r.anoMes == '2026-09').toList();

  List<DailyConsolidatedRecord> get julyRecords =>
      _allDailyRecords.where((r) => r.anoMes == '2026-07').toList();

  List<BusLineOperationRecord> get filteredLineRecords {
    final targetMonth = _selectedMonth == 'ALL' ? '2026-09' : _selectedMonth;
    return _allLineRecords
        .where((l) => l.dataIso.startsWith(targetMonth))
        .toList();
  }

  BusLineOperationRecord? get selectedLineOperation {
    final lines = filteredLineRecords;
    for (final l in lines) {
      if (l.codigoLinha == _selectedLineCode) return l;
    }
    return lines.isNotEmpty ? lines.first : null;
  }

  /// Inicializa os dados do cache local e conecta ao stream WebSocket da API Python.
  Future<void> initialize() async {
    await _reloadFromLocalRepository();
    _wsSubscription = repository.watchRealtimeSyncEvents().listen((event) {
      _isOnlineWithDesktop = true;
      final eventType = event['event'] as String? ?? '';
      if (eventType == 'NEW_DATA_INGESTED') {
        final fname = event['filename'] ?? 'relatório';
        _lastSyncStatusMessage = 'Push recebido ($fname). Sincronizando deltas...';
        notifyListeners();
        synchronizeDeltas();
      } else if (eventType == 'LOCAL_HOT_FOLDER_INGESTED') {
        _reloadFromLocalRepository();
      }
    });

    // Tenta buscar deltas iniciais silenciosamente
    await synchronizeDeltas();
  }

  Future<void> _reloadFromLocalRepository() async {
    _allDailyRecords = await repository.getAllDailyRecords();
    _allLineRecords = await repository.getAllLineOperations();
    _lastSyncEpochMs = await repository.getLastSyncEpochMs();
    notifyListeners();
  }

  void setExecutionMode(AppExecutionMode mode) {
    if (_executionMode == mode) return;
    _executionMode = mode;
    _lastSyncStatusMessage = mode == AppExecutionMode.desktopLocal
        ? 'Modo Desktop: Acesso direto aos dados locais da máquina'
        : 'Modo Mobile Espelho: Sincronizado via Delta Sync + Cache Offline';
    notifyListeners();
  }

  void setSelectedMonth(String month) {
    _selectedMonth = month;
    notifyListeners();
  }

  void setSelectedLineCode(String code) {
    _selectedLineCode = code.padLeft(2, '0');
    notifyListeners();
  }

  /// Executa a sincronização incremental buscando apenas registros alterados após `_lastSyncEpochMs`.
  Future<void> synchronizeDeltas() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    try {
      var totalUpdated = 0;
      var since = await repository.getLastSyncEpochMs();
      while (true) {
        final payload = await repository.fetchRemoteDeltas(since);
        _isOnlineWithDesktop = true;
        if (!payload.hasUpdates) break;

        await repository.saveDeltasToLocalCache(
          dailyDeltas: payload.diarioDeltas,
          lineDeltas: payload.linhasDeltas,
          newSyncEpochMs: payload.latestEpochMs,
        );
        totalUpdated += payload.diarioDeltas.length + payload.linhasDeltas.length;
        // Sem avanço do cursor não há o que paginar (evita laço infinito).
        if (!payload.hasMore || payload.latestEpochMs <= since) break;
        since = payload.latestEpochMs;
      }

      if (totalUpdated > 0) {
        await _reloadFromLocalRepository();
        _lastSyncStatusMessage =
            'Sincronizado ($totalUpdated deltas aplicados)';
      } else {
        _lastSyncStatusMessage = 'Espelho 100% atualizado com o Desktop';
      }
    } catch (_) {
      _isOnlineWithDesktop = false;
      _lastSyncStatusMessage = _executionMode == AppExecutionMode.desktopLocal
          ? 'Operando com Base Local (Desktop)'
          : 'Modo Offline (Exibindo Cache Local SQLite/Prefs)';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Simula a chegada de um novo arquivo na Hot Folder para demonstração imediata
  /// do fluxo Hot Folder -> MongoDB Upsert -> WebSocket Push -> Delta Sync no Celular.
  Future<void> simulateHotFolderArrival() async {
    final nextDayNumber = septemberRecords.length + 1;
    final dayStr = nextDayNumber.toString().padLeft(2, '0');
    final newDateIso = '2026-09-$dayStr';

    final newRecord = DailyConsolidatedRecord(
      id: newDateIso,
      dataIso: newDateIso,
      diaSemana: 'Ter',
      frota: const FleetMetrics(veiculosTotal: 54, maxVeiculosFaixa: 48),
      viagens: const TripsMetrics(
        programadas: 1290,
        realizadas: 1289,
        diferenca: 1,
        manha: PeriodTrips(programadas: 498, realizadas: 498),
        tarde: PeriodTrips(programadas: 442, realizadas: 441),
        noite: PeriodTrips(programadas: 350, realizadas: 350),
      ),
      quilometragem: const MileageMetrics(
        produtiva: 9640.5,
        improdutiva: 492.0,
        total: 10132.5,
      ),
      passageiros: const PassengerMetrics(
        catraca: 8120,
        antecipados: 3290,
        naoPagantes: 33150,
        total: 44560,
      ),
      resumoFaixasHorarias: septemberRecords.isEmpty
          ? const []
          : septemberRecords.first.resumoFaixasHorarias,
      syncEpochMs: DateTime.now().millisecondsSinceEpoch,
      versao: 1,
    );

    await repository.saveDeltasToLocalCache(
      dailyDeltas: [newRecord],
      lineDeltas: const [],
      newSyncEpochMs: newRecord.syncEpochMs,
    );
    await _reloadFromLocalRepository();
    _lastSyncStatusMessage =
        'Hot Folder: Dia $newDateIso ingerido e espelhado para o Mobile!';
    notifyListeners();
  }

  Map<String, dynamic> computeAggregatedKpis(List<DailyConsolidatedRecord> records) {
    if (records.isEmpty) {
      return {
        'dias': 0,
        'totalPassageiros': 0,
        'mediaDiariaPassageiros': 0,
        'pagantesCatraca': 0,
        'antecipados': 0,
        'gratuidades': 0,
        'taxaGratuidade': 0.0,
        'viagensProgramadas': 0,
        'viagensRealizadas': 0,
        'viagensPerdidas': 0,
        'fcvPercentual': 0.0,
        'kmProdutivo': 0.0,
        'kmImprodutivo': 0.0,
        'kmTotal': 0.0,
        'pctKmProdutivo': 0.0,
        'pctKmImprodutivo': 0.0,
        'frotaMax': 0,
        'picoSimultaneo': 0,
        'ipk': 0.0,
      };
    }

    int totalPass = 0;
    int catraca = 0;
    int antecipados = 0;
    int gratuidades = 0;
    int vProg = 0;
    int vRealiz = 0;
    double kmProd = 0.0;
    double kmImprod = 0.0;
    int frotaMax = 0;
    int picoSimultaneo = 0;

    for (final r in records) {
      totalPass += r.passageiros.total;
      catraca += r.passageiros.catraca;
      antecipados += r.passageiros.antecipados;
      gratuidades += r.passageiros.naoPagantes;
      vProg += r.viagens.programadas;
      vRealiz += r.viagens.realizadas;
      kmProd += r.quilometragem.produtiva;
      kmImprod += r.quilometragem.improdutiva;
      if (r.frota.veiculosTotal > frotaMax) frotaMax = r.frota.veiculosTotal;
      if (r.frota.maxVeiculosFaixa > picoSimultaneo) {
        picoSimultaneo = r.frota.maxVeiculosFaixa;
      }
    }

    final kmTotal = kmProd + kmImprod;
    final fcv = vProg > 0 ? (vRealiz / vProg) * 100.0 : 0.0;
    final taxaGrat = totalPass > 0 ? (gratuidades / totalPass) * 100.0 : 0.0;
    final ipk = kmProd > 0 ? totalPass / kmProd : 0.0;

    return {
      'dias': records.length,
      'totalPassageiros': totalPass,
      'mediaDiariaPassageiros': (totalPass / records.length).round(),
      'pagantesCatraca': catraca,
      'antecipados': antecipados,
      'gratuidades': gratuidades,
      'taxaGratuidade': taxaGrat,
      'viagensProgramadas': vProg,
      'viagensRealizadas': vRealiz,
      'viagensPerdidas': vProg - vRealiz,
      'fcvPercentual': fcv,
      'kmProdutivo': kmProd,
      'kmImprodutivo': kmImprod,
      'kmTotal': kmTotal,
      'pctKmProdutivo': kmTotal > 0 ? (kmProd / kmTotal) * 100.0 : 0.0,
      'pctKmImprodutivo': kmTotal > 0 ? (kmImprod / kmTotal) * 100.0 : 0.0,
      'frotaMax': frotaMax,
      'picoSimultaneo': picoSimultaneo,
      'ipk': ipk,
    };
  }

  @override
  void dispose() {
    _wsSubscription?.cancel();
    super.dispose();
  }
}