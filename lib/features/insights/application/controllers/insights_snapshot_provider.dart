import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/insights_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_controller.dart';
import 'package:nuvora/features/insights/data/datasources/analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/data/repositories/insights_snapshot_repository_impl.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';

final analyticsSnapshotDataSourceProvider =
    Provider<AnalyticsSnapshotDataSource>((ref) {
      return SQLiteAnalyticsSnapshotDataSource();
    });

final insightsSnapshotRepositoryProvider = Provider<InsightsSnapshotRepository>(
  (ref) {
    return InsightsSnapshotRepositoryImpl(
      dataSource: ref.watch(analyticsSnapshotDataSourceProvider),
    );
  },
);

final insightsSnapshotControllerProvider = Provider<InsightsSnapshotController>(
  (ref) {
    return InsightsSnapshotController(
      repository: ref.watch(insightsSnapshotRepositoryProvider),
      loadMetrics: () => ref.read(insightsMetricsProvider.future),
    );
  },
);
