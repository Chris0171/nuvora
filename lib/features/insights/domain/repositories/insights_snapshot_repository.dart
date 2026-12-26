import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';

abstract class InsightsSnapshotRepository {
  Future<int> getDataGeneration();

  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  });

  Future<InsightsSnapshot?> getForPeriodDate(String periodDate);

  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  });
}
