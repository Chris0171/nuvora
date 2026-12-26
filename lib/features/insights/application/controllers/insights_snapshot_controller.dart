import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';

class InsightsSnapshotController {
  const InsightsSnapshotController({
    required this.repository,
    required this.loadMetrics,
  });

  final InsightsSnapshotRepository repository;
  final Future<InsightsMetrics> Function() loadMetrics;

  Future<bool> captureDailySnapshot({DateTime? capturedAt}) async {
    final captureTime = capturedAt ?? DateTime.now();
    final periodDate = InsightsSnapshot.periodDateFor(captureTime);
    if (await repository.getForPeriodDate(periodDate) != null) {
      return false;
    }

    final generation = await repository.getDataGeneration();
    final metrics = await loadMetrics();
    final snapshot = InsightsSnapshot.fromMetrics(
      capturedAt: captureTime,
      metrics: metrics,
    );
    return repository.saveIfAbsent(snapshot, dataGeneration: generation);
  }
}
