import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_controller.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';

void main() {
  test(
    'captures one snapshot per day without recalculating duplicates',
    () async {
      final repository = _MemorySnapshotRepository();
      var metricsLoads = 0;
      final controller = InsightsSnapshotController(
        repository: repository,
        loadMetrics: () async {
          metricsLoads++;
          return _metrics;
        },
      );

      expect(
        await controller.captureDailySnapshot(
          capturedAt: DateTime(2026, 6, 16, 9),
        ),
        isTrue,
      );
      expect(
        await controller.captureDailySnapshot(
          capturedAt: DateTime(2026, 6, 16, 18),
        ),
        isFalse,
      );

      expect(metricsLoads, 1);
      expect(repository.snapshots, hasLength(1));
      expect(repository.snapshots.single.periodDate, '2026-06-16');
    },
  );

  test(
    'records only days actually captured and does not fill missed days',
    () async {
      final repository = _MemorySnapshotRepository();
      final controller = InsightsSnapshotController(
        repository: repository,
        loadMetrics: () async => _metrics,
      );

      await controller.captureDailySnapshot(
        capturedAt: DateTime(2026, 6, 10, 9),
      );
      await controller.captureDailySnapshot(
        capturedAt: DateTime(2026, 6, 14, 9),
      );

      expect(repository.snapshots.map((snapshot) => snapshot.periodDate), [
        '2026-06-10',
        '2026-06-14',
      ]);
    },
  );

  test('propagates persistence errors so a later attempt can retry', () async {
    final repository = _MemorySnapshotRepository()
      ..saveError = StateError('disk unavailable');
    var metricsLoads = 0;
    final controller = InsightsSnapshotController(
      repository: repository,
      loadMetrics: () async {
        metricsLoads++;
        return _metrics;
      },
    );
    final captureTime = DateTime(2026, 6, 16, 9);

    await expectLater(
      controller.captureDailySnapshot(capturedAt: captureTime),
      throwsA(isA<StateError>()),
    );
    repository.saveError = null;
    expect(
      await controller.captureDailySnapshot(capturedAt: captureTime),
      isTrue,
    );
    expect(metricsLoads, 2);
  });
}

const _metrics = InsightsMetrics(
  totalTasks: 2,
  completedTasks: 1,
  pendingTasks: 1,
  completionRate: 0.5,
  productivityScore: 10,
  consistencyLevel: 'Low consistency',
  completedThisWeek: 1,
  createdNotesThisWeek: 0,
  weeklyProductivity: 65,
  currentStreakDays: 1,
  bestStreakDays: 1,
  totalSignals: 2,
  hasAnyData: true,
  weeklyBars: [],
  totalNotes: 0,
  totalReminders: 0,
  activeReminders: 0,
  inactiveReminders: 0,
);

class _MemorySnapshotRepository implements InsightsSnapshotRepository {
  final Map<String, InsightsSnapshot> _snapshots = {};
  Object? saveError;

  List<InsightsSnapshot> get snapshots => _snapshots.values.toList();

  @override
  Future<int> getDataGeneration() async => 0;

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async {
    final error = saveError;
    if (error != null) throw error;
    if (_snapshots.containsKey(snapshot.periodDate)) return false;
    _snapshots[snapshot.periodDate] = snapshot;
    return true;
  }

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async {
    return _snapshots[periodDate];
  }

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async {
    return snapshots.where((snapshot) {
      return (fromPeriodDate == null ||
              snapshot.periodDate.compareTo(fromPeriodDate) >= 0) &&
          (toPeriodDate == null ||
              snapshot.periodDate.compareTo(toPeriodDate) <= 0);
    }).toList();
  }
}
