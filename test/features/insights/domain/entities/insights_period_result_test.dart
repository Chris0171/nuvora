import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';

void main() {
  final week = AnalyticsPeriod(
    type: AnalyticsPeriodType.week,
    anchor: DateTime(2026, 6, 10),
  );

  test('represents an empty period without synthesizing zero metrics', () {
    final result = InsightsPeriodResult(period: week, snapshots: const []);

    expect(result.coverage, InsightsPeriodCoverage.noData);
    expect(result.latestSnapshot, isNull);
    expect(result.availableSnapshotCount, 0);
    expect(result.expectedSnapshotCount, 7);
  });

  test('represents a year without records as unavailable', () {
    final year = AnalyticsPeriod(
      type: AnalyticsPeriodType.year,
      anchor: DateTime(2026, 9, 1),
    );
    final result = InsightsPeriodResult(period: year, snapshots: const []);

    expect(result.coverage, InsightsPeriodCoverage.noData);
    expect(result.expectedSnapshotCount, 365);
    expect(result.latestSnapshot, isNull);
  });

  test('keeps sparse snapshots and uses the latest state without summing', () {
    final result = InsightsPeriodResult(
      period: week,
      snapshots: [
        _snapshot(DateTime(2026, 6, 10), totalTasks: 2),
        _snapshot(DateTime(2026, 6, 8), totalTasks: 1),
        _snapshot(DateTime(2026, 6, 20), totalTasks: 99),
      ],
    );

    expect(result.coverage, InsightsPeriodCoverage.partial);
    expect(result.availableSnapshotCount, 2);
    expect(result.snapshots.map((snapshot) => snapshot.periodDate), [
      '2026-06-08',
      '2026-06-10',
    ]);
    expect(result.latestSnapshot?.totalTasks, 2);
  });

  test(
    'marks a period complete only when every calendar day is represented',
    () {
      final snapshots = List.generate(
        7,
        (index) => _snapshot(DateTime(2026, 6, 8 + index), totalTasks: index),
      );
      final result = InsightsPeriodResult(period: week, snapshots: snapshots);

      expect(result.coverage, InsightsPeriodCoverage.complete);
      expect(result.availableSnapshotCount, 7);
    },
  );
}

InsightsSnapshot _snapshot(DateTime date, {required int totalTasks}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(date);
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: date,
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: totalTasks,
    pendingTasks: 0,
    completionRate: totalTasks == 0 ? 0 : 1,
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
