import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';

void main() {
  test('queries a single day and exposes its snapshot when present', () async {
    final repository = _RecordingSnapshotRepository(
      snapshots: [_snapshot(DateTime(2026, 6, 16))],
    );
    final container = ProviderContainer(
      overrides: [
        insightsSnapshotRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(selectedInsightsPeriodProvider.notifier)
        .state = AnalyticsPeriod(
      type: AnalyticsPeriodType.day,
      anchor: DateTime(2026, 6, 16),
    );

    final result = await container.read(insightsPeriodResultProvider.future);

    expect(repository.queries.last, ('2026-06-16', '2026-06-16'));
    expect(result.coverage, InsightsPeriodCoverage.complete);
    expect(result.latestSnapshot?.periodDate, '2026-06-16');
  });

  test(
    'queries only the selected period and updates when its type changes',
    () async {
      final repository = _RecordingSnapshotRepository(
        snapshots: [
          _snapshot(DateTime(2025, 12, 29)),
          _snapshot(DateTime(2026, 1, 1)),
          _snapshot(DateTime(2026, 2, 3)),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          insightsSnapshotRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      container
          .read(selectedInsightsPeriodProvider.notifier)
          .state = AnalyticsPeriod(
        type: AnalyticsPeriodType.week,
        anchor: DateTime(2026, 1, 1),
      );

      final weekResult = await container.read(
        insightsPeriodResultProvider.future,
      );

      expect(repository.queries.last, ('2025-12-29', '2026-01-04'));
      expect(weekResult.expectedSnapshotCount, 7);
      expect(weekResult.availableSnapshotCount, 2);

      container
          .read(selectedInsightsPeriodProvider.notifier)
          .state = AnalyticsPeriod(
        type: AnalyticsPeriodType.month,
        anchor: DateTime(2026, 2, 15),
      );
      final monthResult = await container.read(
        insightsPeriodResultProvider.future,
      );

      expect(repository.queries.last, ('2026-02-01', '2026-02-28'));
      expect(monthResult.period.type, AnalyticsPeriodType.month);
    },
  );

  test('propagates repository errors for retryable UI state', () async {
    final repository = _RecordingSnapshotRepository()
      ..failure = StateError('database unavailable');
    final container = ProviderContainer(
      overrides: [
        insightsSnapshotRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(insightsPeriodResultProvider.future),
      throwsA(isA<StateError>()),
    );
  });
}

class _RecordingSnapshotRepository implements InsightsSnapshotRepository {
  _RecordingSnapshotRepository({this.snapshots = const []});

  final List<(String?, String?)> queries = [];
  final List<InsightsSnapshot> snapshots;
  Object? failure;

  @override
  Future<int> getDataGeneration() async => 0;

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async => true;

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async => null;

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async {
    final error = failure;
    if (error != null) throw error;
    queries.add((fromPeriodDate, toPeriodDate));
    return snapshots.where((snapshot) {
      return (fromPeriodDate == null ||
              snapshot.periodDate.compareTo(fromPeriodDate) >= 0) &&
          (toPeriodDate == null ||
              snapshot.periodDate.compareTo(toPeriodDate) <= 0);
    }).toList();
  }
}

InsightsSnapshot _snapshot(DateTime date) {
  final dateKey = AnalyticsPeriod.dateKeyFor(date);
  return InsightsSnapshot(
    id: dateKey,
    periodDate: dateKey,
    capturedAt: date,
    metricsSchemaVersion: 1,
    totalTasks: 0,
    completedTasks: 0,
    pendingTasks: 0,
    completionRate: 0,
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
