import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/insights/domain/services/productivity_metrics_calculator.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

void main() {
  const calculator = ProductivityMetricsCalculator();
  final now = DateTime(2025, 5, 7, 12);

  test(
    'completion excludes archived/deleted tasks and counts recurring rows once',
    () {
      final period = AnalyticsPeriod(
        type: AnalyticsPeriodType.day,
        anchor: now,
      );
      final result = _calculate(
        calculator,
        now: now,
        selectedPeriod: period,
        activeTasks: [
          _task(
            'completed-daily',
            isCompleted: true,
            repeatType: RepeatType.daily,
            dueDate: DateTime(2025, 5, 6),
          ),
          _task('pending-today', dueDate: DateTime(2025, 5, 7)),
          _task(
            'overdue-monthly',
            repeatType: RepeatType.monthly,
            dueDate: DateTime(2025, 5, 6),
          ),
          _task('archived', isCompleted: true, archived: true),
          _task('deleted', deletedAt: now),
        ],
      );

      expect(result.completion.isAvailable, isTrue);
      expect(result.completion.totalTasks, 3);
      expect(result.completion.completedTasks, 1);
      expect(result.completion.pendingTasks, 2);
      expect(result.completion.overdueTasks, 1);
      expect(result.completion.completionRate, closeTo(1 / 3, 0.00001));
    },
  );

  test(
    'empty active task set has no completion rate or focus distribution',
    () {
      final result = _calculate(
        calculator,
        now: now,
        selectedPeriod: AnalyticsPeriod(
          type: AnalyticsPeriodType.day,
          anchor: now,
        ),
      );

      expect(result.completion.isAvailable, isFalse);
      expect(result.completion.totalTasks, isNull);
      expect(result.completion.completionRate, isNull);
      expect(result.focus.isAvailable, isFalse);
      expect(result.focus.completedTaskCount, isNull);
    },
  );

  test(
    'consistency and streak remain unavailable without completion events',
    () {
      final period = AnalyticsPeriod(
        type: AnalyticsPeriodType.week,
        anchor: now,
      );
      final result = _calculate(
        calculator,
        now: now,
        selectedPeriod: period,
        activeTasks: [
          _task('edited', isCompleted: true, updatedAt: DateTime(2025, 5, 6)),
        ],
        selectedSnapshots: [
          _snapshot(period.startDate, total: 1, completed: 1),
        ],
      );

      expect(result.consistency.isAvailable, isFalse);
      expect(result.consistency.recordedSnapshotDays, 1);
      expect(result.consistency.expectedSnapshotDays, 7);
      expect(result.streak.isAvailable, isFalse);
      expect(result.streak.explanation, contains('confirmed completion dates'));
    },
  );

  test('focus distributes completed active tasks by category and priority', () {
    final result = _calculate(
      calculator,
      now: now,
      selectedPeriod: AnalyticsPeriod(
        type: AnalyticsPeriodType.day,
        anchor: now,
      ),
      categories: const [Category(id: 'work', name: 'Work')],
      activeTasks: [
        _task(
          'one',
          isCompleted: true,
          categoryId: 'work',
          priority: Priority.high,
        ),
        _task(
          'two',
          isCompleted: true,
          categoryId: 'work',
          priority: Priority.low,
        ),
        _task('three', isCompleted: true, priority: Priority.urgent),
        _task(
          'archived',
          isCompleted: true,
          categoryId: 'work',
          archived: true,
        ),
      ],
    );

    expect(result.focus.isAvailable, isTrue);
    expect(result.focus.completedTaskCount, 3);
    expect(result.focus.categories, hasLength(2));
    expect(result.focus.categories.first.label, 'Work');
    expect(result.focus.categories.first.taskCount, 2);
    expect(result.focus.categories.first.share, closeTo(2 / 3, 0.00001));
    expect(result.focus.categories.last.label, 'Uncategorized');
    expect(result.focus.priorities.map((entry) => entry.priority), [
      Priority.low,
      Priority.high,
      Priority.urgent,
    ]);
    expect(result.focus.explanation, contains('time spent are not recorded'));
  });

  test(
    'trend compares latest same-version states and reports absolute and relative changes',
    () {
      final selected = AnalyticsPeriod(
        type: AnalyticsPeriodType.week,
        anchor: now,
      );
      final comparison = selected.shift(-1);
      final currentResult = InsightsPeriodResult(
        period: selected,
        snapshots: [
          _snapshot(selected.startDate, total: 4, completed: 2),
          _snapshot(selected.endDate, total: 5, completed: 3),
        ],
      );
      final previousResult = InsightsPeriodResult(
        period: comparison,
        snapshots: [_snapshot(comparison.startDate, total: 4, completed: 1)],
      );

      final metrics = _calculate(
        calculator,
        now: now,
        selectedPeriod: selected,
        selectedSnapshots: currentResult.snapshots,
        comparisonSnapshots: previousResult.snapshots,
      );

      expect(metrics.trends.isAvailable, isTrue);
      expect(metrics.trends.completedTaskStateChange, 2);
      expect(
        metrics.trends.completedTaskRelativeChangePercent,
        closeTo(200, 0.00001),
      );
      expect(
        metrics.trends.completionRateChangePercentagePoints,
        closeTo(35, 0.00001),
      );
      expect(
        metrics.trends.completionRateRelativeChangePercent,
        closeTo(140, 0.00001),
      );
    },
  );

  test(
    'relative trend is unavailable for zero baselines, absolute change remains',
    () {
      final selected = AnalyticsPeriod(
        type: AnalyticsPeriodType.day,
        anchor: now,
      );
      final comparison = selected.shift(-1);
      final metrics = _calculate(
        calculator,
        now: now,
        selectedPeriod: selected,
        selectedSnapshots: [
          _snapshot(selected.startDate, total: 4, completed: 1),
        ],
        comparisonSnapshots: [
          _snapshot(comparison.startDate, total: 0, completed: 0),
        ],
      );

      expect(metrics.trends.isAvailable, isTrue);
      expect(metrics.trends.completedTaskStateChange, 1);
      expect(metrics.trends.completedTaskRelativeChangePercent, isNull);
      expect(metrics.trends.completionRateChangePercentagePoints, isNull);
      expect(metrics.trends.completionRateRelativeChangePercent, isNull);
    },
  );

  test('trend is unavailable when either period lacks a snapshot', () {
    final selected = AnalyticsPeriod(
      type: AnalyticsPeriodType.month,
      anchor: now,
    );
    final metrics = _calculate(
      calculator,
      now: now,
      selectedPeriod: selected,
      comparisonSnapshots: [
        _snapshot(selected.shift(-1).startDate, total: 2, completed: 1),
      ],
    );

    expect(metrics.trends.isAvailable, isFalse);
    expect(metrics.trends.completedTaskStateChange, isNull);
    expect(metrics.trends.unavailableReason, contains('required in both'));
  });

  test('trend rejects snapshots with incompatible metric schema versions', () {
    final selected = AnalyticsPeriod(
      type: AnalyticsPeriodType.year,
      anchor: now,
    );
    final metrics = _calculate(
      calculator,
      now: now,
      selectedPeriod: selected,
      selectedSnapshots: [
        _snapshot(selected.startDate, total: 2, completed: 1, schemaVersion: 2),
      ],
      comparisonSnapshots: [
        _snapshot(
          selected.shift(-1).startDate,
          total: 2,
          completed: 1,
          schemaVersion: 1,
        ),
      ],
    );

    expect(metrics.trends.isAvailable, isFalse);
    expect(
      metrics.trends.unavailableReason,
      contains('different metric schema'),
    );
  });
}

ProductivityMetrics _calculate(
  ProductivityMetricsCalculator calculator, {
  required DateTime now,
  required AnalyticsPeriod selectedPeriod,
  List<Task> activeTasks = const [],
  List<Category> categories = const [],
  List<InsightsSnapshot> selectedSnapshots = const [],
  List<InsightsSnapshot> comparisonSnapshots = const [],
}) {
  return calculator.calculate(
    activeTasks: activeTasks,
    categories: categories,
    now: now,
    selectedPeriod: selectedPeriod,
    selectedPeriodResult: InsightsPeriodResult(
      period: selectedPeriod,
      snapshots: selectedSnapshots,
    ),
    comparisonPeriodResult: InsightsPeriodResult(
      period: selectedPeriod.shift(-1),
      snapshots: comparisonSnapshots,
    ),
  );
}

Task _task(
  String id, {
  bool isCompleted = false,
  bool archived = false,
  DateTime? deletedAt,
  DateTime? updatedAt,
  DateTime? dueDate,
  String? categoryId,
  Priority priority = Priority.medium,
  RepeatType repeatType = RepeatType.none,
}) {
  return Task(
    id: id,
    title: id,
    createdAt: DateTime(2025, 5, 1),
    updatedAt: updatedAt,
    dueDate: dueDate,
    isCompleted: isCompleted,
    priority: priority,
    categoryId: categoryId,
    repeatType: repeatType,
    archived: archived,
    deletedAt: deletedAt,
  );
}

InsightsSnapshot _snapshot(
  DateTime date, {
  required int total,
  required int completed,
  int schemaVersion = 1,
}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(date);
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: date,
    metricsSchemaVersion: schemaVersion,
    totalTasks: total,
    completedTasks: completed,
    pendingTasks: total - completed,
    completionRate: total == 0 ? 0 : completed / total,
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
