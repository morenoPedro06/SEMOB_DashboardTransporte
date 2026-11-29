import 'package:flutter_test/flutter_test.dart';
import 'package:semob_app/application/services/semob_sync_application_service.dart';
import 'package:semob_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:semob_app/infrastructure/repos/semob_sync_repository.dart';

void main() {
  test('sem viagens nem km importados, FCV/km improdutivo/IPK são nulos (não 0%)', () {
    final service = SemobSyncApplicationService(repository: SemobSyncRepository());
    final summary = DashboardSummary.fromKpis(service.computeAggregatedKpis([]));

    expect(summary.fcvPercentual, isNull);
    expect(summary.pctKmImprodutivo, isNull);
    expect(summary.ipk, isNull);
  });
}
