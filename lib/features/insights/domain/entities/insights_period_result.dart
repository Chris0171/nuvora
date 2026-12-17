import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';

enum InsightsPeriodCoverage { noData, partial, complete }

class InsightsPeriodResult {
  InsightsPeriodResult({
    required this.period,
    required List<InsightsSnapshot> snapshots,
  }) : snapshots = List.unmodifiable(_orderedSnapshots(period, snapshots));

  final AnalyticsPeriod period;
  final List<InsightsSnapshot> snapshots;

  int get availableSnapshotCount => snapshots.length;
  int get expectedSnapshotCount => period.expectedSnapshotCount;

  InsightsPeriodCoverage get coverage {
    if (snapshots.isEmpty) return InsightsPeriodCoverage.noData;
    return snapshots.length == expectedSnapshotCount
        ? InsightsPeriodCoverage.complete
        : InsightsPeriodCoverage.partial;
  }

  // These are point-in-time metrics; use the last record, never their sum.
  InsightsSnapshot? get latestSnapshot =>
      snapshots.isEmpty ? null : snapshots.last;
}

List<InsightsSnapshot> _orderedSnapshots(
  AnalyticsPeriod period,
  List<InsightsSnapshot> snapshots,
) {
  final ordered =
      snapshots
          .where(
            (snapshot) =>
                snapshot.periodDate.compareTo(period.startDateKey) >= 0 &&
                snapshot.periodDate.compareTo(period.endDateKey) <= 0,
          )
          .toList()
        ..sort(
          (first, second) => first.periodDate.compareTo(second.periodDate),
        );
  return ordered;
}
