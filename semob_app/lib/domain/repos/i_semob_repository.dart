import '../entities/semob_entities.dart';

/// Reconstruído a partir do uso em SemobSyncRepository e
/// SemobSyncApplicationService — este arquivo não veio com os outros 3,
/// então o contrato abaixo é inferido, não suposto: cada método espelha
/// exatamente uma chamada real já existente no código enviado.
abstract interface class ISemobAnalyticsRepository {
  Future<List<DailyConsolidatedRecord>> getAllDailyRecords();

  Future<List<BusLineOperationRecord>> getAllLineOperations();

  Future<int> getLastSyncEpochMs();

  Future<void> saveDeltasToLocalCache({
    required List<DailyConsolidatedRecord> dailyDeltas,
    required List<BusLineOperationRecord> lineDeltas,
    required int newSyncEpochMs,
  });

  Future<DeltaSyncPayload> fetchRemoteDeltas(int sinceEpochMs);

  Stream<Map<String, dynamic>> watchRealtimeSyncEvents();
}
