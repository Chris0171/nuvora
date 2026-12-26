import 'package:nuvora/features/insights/data/datasources/analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';

class InsightsSnapshotRepositoryImpl implements InsightsSnapshotRepository {
  const InsightsSnapshotRepositoryImpl({required this.dataSource});

  final AnalyticsSnapshotDataSource dataSource;

  @override
  Future<int> getDataGeneration() => dataSource.getDataGeneration();

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) {
    return dataSource.insertIfAbsent(snapshot, dataGeneration: dataGeneration);
  }

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) {
    return dataSource.getForPeriodDate(periodDate);
  }

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) {
    return dataSource.getHistory(
      fromPeriodDate: fromPeriodDate,
      toPeriodDate: toPeriodDate,
    );
  }
}
