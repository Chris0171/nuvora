import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insights_chart_data.dart';
import 'package:nuvora/features/insights/domain/services/productivity_metrics_calculator.dart';

void main() {
  test(
    'projects only recorded snapshots and omits rate without a denominator',
    () {
      final now = DateTime(2025, 5, 7, 12);
      final period = AnalyticsPeriod(
        type: AnalyticsPeriodType.week,
        anchor: now,
      );
      final currentResult = InsightsPeriodResult(
        period: period,
        snapshots: [
          _snapshot(period.startDate, totalTasks: 4, completedTasks: 2),
          _snapshot(
            period.startDate.add(const Duration(days: 2)),
            totalTasks: 0,
            completedTasks: 0,
          ),
        ],
      );
      final previousPeriod = period.shift(-1);
      final previousResult = InsightsPeriodResult(
        period: previousPeriod,
        snapshots: [
          _snapshot(previousPeriod.startDate, totalTasks: 2, completedTasks: 1),
        ],
      );
      final metrics = const ProductivityMetricsCalculator().calculate(
        activeTasks: const [],
        categories: const [],
        now: now,
        selectedPeriod: period,
        selectedPeriodResult: currentResult,
        comparisonPeriodResult: previousResult,
      );

      final data = InsightsChartData.fromMetrics(metrics);

      expect(data.period, period);
      expect(data.availableSnapshotCount, 2);
      expect(data.expectedSnapshotCount, 7);
      expect(data.completionPoints, hasLength(2));
      expect(data.completionPoints.map((point) => point.periodDate), [
        AnalyticsPeriod.dateKeyFor(period.startDate),
        AnalyticsPeriod.dateKeyFor(
          period.startDate.add(const Duration(days: 2)),
        ),
      ]);
      expect(data.completionPoints.first.completionRate, 0.5);
      expect(data.completionPoints.last.completionRate, isNull);
      expect(data.trends.isAvailable, isTrue);
    },
  );

  test(
    'empty history stays empty rather than synthesizing zero-value points',
    () {
      final now = DateTime(2025, 5, 7);
      final period = AnalyticsPeriod(
        type: AnalyticsPeriodType.month,
        anchor: now,
      );
      final metrics = const ProductivityMetricsCalculator().calculate(
        activeTasks: const [],
        categories: const [],
        now: now,
        selectedPeriod: period,
        selectedPeriodResult: InsightsPeriodResult(
          period: period,
          snapshots: const [],
        ),
        comparisonPeriodResult: InsightsPeriodResult(
          period: period.shift(-1),
          snapshots: const [],
        ),
      );

      final data = InsightsChartData.fromMetrics(metrics);

      expect(data.availableSnapshotCount, 0);
      expect(data.completionPoints, isEmpty);
      expect(data.trends.isAvailable, isFalse);
    },
  );
}

InsightsSnapshot _snapshot(
  DateTime date, {
  required int totalTasks,
  required int completedTasks,
}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(date);
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: date,
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: completedTasks,
    pendingTasks: totalTasks - completedTasks,
    completionRate: totalTasks == 0 ? 0 : completedTasks / totalTasks,
    productivityScore: 0,
    completedThisWeek: 0,
    createdNotesThisWeek: 0,
    weeklyProductivity: 0,
    totalNotes: 0,
    totalReminders: 0,
    activeReminders: 0,
    inactiveReminders: 0,
  );
}
