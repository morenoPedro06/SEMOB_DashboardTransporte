import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../domain/entities/semob_entities.dart';
import '../../domain/repos/i_semob_repository.dart';

/// Implementação da Camada de Infraestrutura (DDD):
/// Gerencia a persistência em cache local (Offline-First), a busca incremental
/// de Deltas (`GET /api/v1/sync/deltas?since_epoch_ms=...`) e a escuta do
/// WebSocket (`ws://<host>:8000/ws/sync`) disparado pela Hot Folder em Python.
class SemobSyncRepository implements ISemobAnalyticsRepository {
  static const String _kDailyCacheKey = 'semob_cache_consolidado_diario_v2';
  static const String _kLinesCacheKey = 'semob_cache_operacao_linhas_v2';
  static const String _kLastEpochKey = 'semob_last_sync_epoch_ms_v2';

  final String apiBaseUrl;
  final String wsUrl;
  final http.Client _httpClient;

  // Cache em memória de rápido acesso sincronizado com o armazenamento persistente local
  final Map<String, DailyConsolidatedRecord> _dailyMemoryCache = {};
  final Map<String, BusLineOperationRecord> _linesMemoryCache = {};
  int _lastSyncEpochMs = 0;
  bool _initialized = false;

  WebSocketChannel? _wsChannel;
  final StreamController<Map<String, dynamic>> _syncEventsController =
      StreamController<Map<String, dynamic>>.broadcast();

  SemobSyncRepository({
    this.apiBaseUrl = 'http://localhost:8000',
    this.wsUrl = '',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    // Carrega diretamente os Deltas já salvos no Cache Persistente do Dispositivo (Uso Offline)
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastSyncEpochMs = prefs.getInt(_kLastEpochKey) ?? 0;

      final cachedDailyJson = prefs.getString(_kDailyCacheKey);
      if (cachedDailyJson != null && cachedDailyJson.isNotEmpty) {
        final List<dynamic> decoded =
            jsonDecode(cachedDailyJson) as List<dynamic>;
        for (final item in decoded) {
          final record =
              DailyConsolidatedRecord.fromJson(item as Map<String, dynamic>);
          _dailyMemoryCache[record.id] = record;
        }
      }

      final cachedLinesJson = prefs.getString(_kLinesCacheKey);
      if (cachedLinesJson != null && cachedLinesJson.isNotEmpty) {
        final List<dynamic> decoded =
            jsonDecode(cachedLinesJson) as List<dynamic>;
        for (final item in decoded) {
          final record =
              BusLineOperationRecord.fromJson(item as Map<String, dynamic>);
          _linesMemoryCache[record.id] = record;
        }
      }
    } catch (_) {
      // Fallback seguro em memória caso o armazenamento nativo não esteja disponível em testes
    }

    _initialized = true;
  }

  @override
  Future<List<DailyConsolidatedRecord>> getAllDailyRecords() async {
    await _ensureInitialized();
    final list = _dailyMemoryCache.values.toList();
    list.sort((a, b) => a.dataIso.compareTo(b.dataIso));
    return list;
  }

  @override
  Future<List<BusLineOperationRecord>> getAllLineOperations() async {
    await _ensureInitialized();
    final list = _linesMemoryCache.values.toList();
    list.sort((a, b) {
      final cmpDate = a.dataIso.compareTo(b.dataIso);
      if (cmpDate != 0) return cmpDate;
      return a.codigoLinha.compareTo(b.codigoLinha);
    });
    return list;
  }

  @override
  Future<int> getLastSyncEpochMs() async {
    await _ensureInitialized();
    return _lastSyncEpochMs;
  }

  @override
  Future<void> saveDeltasToLocalCache({
    required List<DailyConsolidatedRecord> dailyDeltas,
    required List<BusLineOperationRecord> lineDeltas,
    required int newSyncEpochMs,
  }) async {
    await _ensureInitialized();

    // Merge incremental por chave primária (_id)
    for (final delta in dailyDeltas) {
      _dailyMemoryCache[delta.id] = delta;
    }
    for (final lineDelta in lineDeltas) {
      _linesMemoryCache[lineDelta.id] = lineDelta;
    }
    if (newSyncEpochMs > _lastSyncEpochMs) {
      _lastSyncEpochMs = newSyncEpochMs;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastEpochKey, _lastSyncEpochMs);
      await prefs.setString(
        _kDailyCacheKey,
        jsonEncode(_dailyMemoryCache.values.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _kLinesCacheKey,
        jsonEncode(_linesMemoryCache.values.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Ignora erro de I/O em ambiente de teste unitário puro
    }
  }

  @override
  Future<DeltaSyncPayload> fetchRemoteDeltas(int sinceEpochMs) async {
    final uri = Uri.parse(
      '$apiBaseUrl/api/v1/sync/deltas?since_epoch_ms=$sinceEpochMs',
    );
    final response = await _httpClient
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return DeltaSyncPayload.fromJson(data);
    } else {
      throw Exception(
        'Falha ao buscar deltas da API Python (HTTP ${response.statusCode})',
      );
    }
  }

  @override
  Stream<Map<String, dynamic>> watchRealtimeSyncEvents() {
    _connectWebSocket();
    return _syncEventsController.stream;
  }

  void _connectWebSocket() {
    // Sem URL, o tempo real fica desligado: o painel usa só o Delta Sync.
    if (wsUrl.isEmpty) return;
    try {
      _wsChannel?.sink.close();
      _wsChannel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _wsChannel!.stream.listen(
        (message) {
          if (message is String) {
            final decoded = jsonDecode(message) as Map<String, dynamic>;
            _syncEventsController.add(decoded);
          }
        },
        onError: (_) {},
        cancelOnError: false,
      );
    } catch (_) {
      // Caso o servidor Python esteja offline, o app opera normalmente via cache local
    }
  }

  /// Permite injetar um novo arquivo local diretamente quando rodando no modo Desktop
  Future<void> ingestLocalDocumentDelta(DailyConsolidatedRecord record) async {
    await saveDeltasToLocalCache(
      dailyDeltas: [record],
      lineDeltas: const [],
      newSyncEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
    _syncEventsController.add({
      'event': 'LOCAL_HOT_FOLDER_INGESTED',
      'data': record.dataIso,
    });
  }

  void dispose() {
    _wsChannel?.sink.close();
    _syncEventsController.close();
    _httpClient.close();
  }
}