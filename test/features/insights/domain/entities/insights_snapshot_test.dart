import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';

void main() {
  test('builds a snapshot with local period date and UTC capture time', () {
    final capturedAt = DateTime(2026, 12, 31, 23, 45);
    const metrics = InsightsMetrics(
      totalTasks: 3,
      completedTasks: 2,
      pendingTasks: 1,
      completionRate: 2 / 3,
      productivityScore: 24,
      consistencyLevel: 'Low consistency',
      completedThisWeek: 1,
      createdNotesThisWeek: 1,
      weeklyProductivity: 54,
      currentStreakDays: 1,
      bestStreakDays: 1,
      totalSignals: 5,
      hasAnyData: true,
      weeklyBars: [],
      totalNotes: 2,
      totalReminders: 2,
      activeReminders: 1,
      inactiveReminders: 1,
    );

    final snapshot = InsightsSnapshot.fromMetrics(
      capturedAt: capturedAt,
      metrics: metrics,
    );

    expect(snapshot.id, '2026-12-31');
    expect(snapshot.periodDate, '2026-12-31');
    expect(snapshot.capturedAt, capturedAt.toUtc());
    expect(snapshot.capturedAt.isUtc, isTrue);
    expect(snapshot.metricsSchemaVersion, 1);
    expect(snapshot.completedTasks, 2);
    expect(snapshot.totalNotes, 2);
    expect(snapshot.activeReminders, 1);
  });

  test('rejects invalid date keys and inconsistent metric counts', () {
    expect(
      () => _snapshot(periodDate: '2026-02-30'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => _snapshot(completedTasks: 2, pendingTasks: 0, totalTasks: 1),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => _snapshot(
        totalReminders: 1,
        activeReminders: 1,
        inactiveReminders: 1,
      ),
      throwsA(isA<FormatException>()),
    );
  });
}

InsightsSnapshot _snapshot({
  String periodDate = '2026-06-16',
  int totalTasks = 1,
  int completedTasks = 1,
  int pendingTasks = 0,
  int totalReminders = 0,
  int activeReminders = 0,
  int inactiveReminders = 0,
}) {
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: DateTime.utc(2026, 6, 16, 12),
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: completedTasks,
    pendingTasks: pendingTasks,
    completionRate: totalTasks == 0 ? 0 : completedTasks / totalTasks,
    productivityScore: 10,
    completedThisWeek: 1,
    createdNotesThisWeek: 0,
    weeklyProductivity: 50,
    totalNotes: 0,
    totalReminders: totalReminders,
    activeReminders: activeReminders,
    inactiveReminders: inactiveReminders,
  );
}
