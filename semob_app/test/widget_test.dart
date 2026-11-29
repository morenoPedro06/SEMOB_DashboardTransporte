import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:semob_app/domain/entities/semob_entities.dart';
import 'package:semob_app/infrastructure/repos/semob_sync_repository.dart';
import 'package:semob_app/application/services/semob_sync_application_service.dart';

void main() {
  group('TDD Domínio & Sincronização Incremental (Delta Sync SEMOB)', () {
    test('Deve calcular corretamente FCV %, Taxa de Gratuidade e KM Improdutivo na Entidade', () {
      final rawJson = {
        '_id': '2026-09-01',
        'data': '2026-09-01',
        'dia_semana': 'Ter',
        'frota': {'veiculos_total': 51, 'max_veiculos_faixa': 47},
        'viagens': {
          'programadas': 1280,
          'realizadas': 1280,
          'diferenca': 0,
          'fcv_periodos': {
            'manha': {'programadas': 494, 'realizadas': 494},
            'tarde': {'programadas': 438, 'realizadas': 438},
            'noite': {'programadas': 348, 'realizadas': 348},
          }
        },
        'quilometragem': {'produtiva': 9569.0, 'improdutiva': 511.9, 'total': 10080.9},
        'passageiros': {
          'catraca': 7701,
          'antecipados': 2960,
          'nao_pagantes': 32343,
          'total': 43004
        },
        'metadados': {'sync_epoch_ms': 1792522212450, 'versao': 3}
      };

      final record = DailyConsolidatedRecord.fromJson(rawJson);

      expect(record.id, '2026-09-01');
      expect(record.viagens.fcvPercentual, closeTo(100.0, 0.001));
      expect(record.passageiros.pagantesTotal, 10661);
      expect(record.passageiros.percentualGratuidade, closeTo(75.209, 0.01));
      expect(record.quilometragem.percentualImprodutivo, closeTo(5.077, 0.01));
      expect(record.versao, 3);
      expect(record.syncEpochMs, 1792522212450);
    });

    test('Deve aplicar Merge Incremental de Deltas no Cache Local sem perder registros anteriores', () async {
      // API simulada fora do ar: o teste não pode depender de um backend real.
      final repo = SemobSyncRepository(
        httpClient: MockClient((_) async => http.Response('', 503)),
      );
      final service = SemobSyncApplicationService(
        repository: repo,
        initialMode: AppExecutionMode.mobileMirror,
      );

      await service.initialize();
      final initialCount = service.septemberRecords.length;
      expect(initialCount, 0);

      // Simula a chegada de um novo dia via Hot Folder / Delta Sync
      await service.simulateHotFolderArrival();

      expect(service.septemberRecords.length, initialCount + 1);
      expect(service.septemberRecords.last.dataIso, '2026-09-01');
      expect(service.septemberRecords.last.passageiros.total, 44560);
    });
  });
}