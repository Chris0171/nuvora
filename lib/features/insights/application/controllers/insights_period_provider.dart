import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';

final selectedInsightsPeriodProvider = StateProvider<AnalyticsPeriod>((ref) {
  return AnalyticsPeriod(type: AnalyticsPeriodType.day, anchor: DateTime.now());
});

final insightsPeriodResultProvider = FutureProvider<InsightsPeriodResult>((
  ref,
) async {
  final period = ref.watch(selectedInsightsPeriodProvider);
  final snapshots = await ref
      .read(insightsSnapshotRepositoryProvider)
      .getHistory(
        fromPeriodDate: period.startDateKey,
        toPeriodDate: period.endDateKey,
      );
  return InsightsPeriodResult(period: period, snapshots: snapshots);
});
