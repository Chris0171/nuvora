import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';

abstract class AnalyticsSnapshotDataSource {
  Future<bool> insertIfAbsent(InsightsSnapshot snapshot);

  Future<InsightsSnapshot?> getForPeriodDate(String periodDate);

  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  });
}
