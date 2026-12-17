import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';

class CompletionSnapshotPoint {
  const CompletionSnapshotPoint({
    required this.periodDate,
    required this.completedTasks,
    required this.pendingTasks,
    required this.totalTasks,
    required this.completionRate,
  });

  factory CompletionSnapshotPoint.fromSnapshot(InsightsSnapshot snapshot) {
    return CompletionSnapshotPoint(
      periodDate: snapshot.periodDate,
      completedTasks: snapshot.completedTasks,
      pendingTasks: snapshot.pendingTasks,
      totalTasks: snapshot.totalTasks,
      completionRate: snapshot.totalTasks == 0 ? null : snapshot.completionRate,
    );
  }

  final String periodDate;
  final int completedTasks;
  final int pendingTasks;
  final int totalTasks;
  final double? completionRate;
}

class InsightsChartData {
  InsightsChartData.fromMetrics(ProductivityMetrics metrics)
    : period = metrics.selectedPeriod,
      availableSnapshotCount =
          metrics.trends.periodResult.availableSnapshotCount,
      expectedSnapshotCount = metrics.trends.periodResult.expectedSnapshotCount,
      completionPoints = List.unmodifiable(
        metrics.trends.periodResult.snapshots.map(
          CompletionSnapshotPoint.fromSnapshot,
        ),
      ),
      focus = metrics.focus,
      consistency = metrics.consistency,
      streak = metrics.streak,
      trends = metrics.trends;

  final AnalyticsPeriod period;
  final int availableSnapshotCount;
  final int expectedSnapshotCount;
  final List<CompletionSnapshotPoint> completionPoints;
  final FocusMetric focus;
  final ConsistencyMetric consistency;
  final StreakMetric streak;
  final ProductivityTrendMetric trends;
}
