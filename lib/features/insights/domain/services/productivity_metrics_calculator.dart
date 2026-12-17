import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

class ProductivityMetricsCalculator {
  const ProductivityMetricsCalculator();

  /// Uses persisted state only; it never infers completion dates from edits.
  ProductivityMetrics calculate({
    required Iterable<Task> activeTasks,
    required List<Category> categories,
    required DateTime now,
    required AnalyticsPeriod selectedPeriod,
    required InsightsPeriodResult selectedPeriodResult,
    required InsightsPeriodResult comparisonPeriodResult,
  }) {
    final asOfPeriod = AnalyticsPeriod(
      type: AnalyticsPeriodType.day,
      anchor: now,
    );
    final eligibleTasks = activeTasks
        .where((task) => !task.archived && task.deletedAt == null)
        .toList(growable: false);
    final completion = _calculateCompletion(eligibleTasks, asOfPeriod, now);
    final focus = _calculateFocus(eligibleTasks, categories, asOfPeriod);
    final capturedDays = selectedPeriodResult.availableSnapshotCount;
    final expectedDays = selectedPeriodResult.expectedSnapshotCount;

    return ProductivityMetrics(
      selectedPeriod: selectedPeriod,
      completion: completion,
      consistency: ConsistencyMetric(
        period: selectedPeriod,
        recordedSnapshotDays: capturedDays,
        expectedSnapshotDays: expectedDays,
        explanation:
            'Unavailable: tasks have no reliable completion timestamp or '
            'daily completion events. updatedAt also changes when a task is '
            'edited; snapshot coverage is not proof of activity.',
      ),
      streak: StreakMetric(
        period: selectedPeriod,
        recordedSnapshotDays: capturedDays,
        expectedSnapshotDays: expectedDays,
        explanation:
            'Unavailable: snapshots record task state, not confirmed '
            'completion dates. A missing snapshot cannot confirm an inactive '
            'day or safely extend a streak.',
      ),
      focus: focus,
      trends: _calculateTrend(selectedPeriodResult, comparisonPeriodResult),
    );
  }

  CompletionMetric _calculateCompletion(
    List<Task> tasks,
    AnalyticsPeriod asOfPeriod,
    DateTime now,
  ) {
    if (tasks.isEmpty) {
      return CompletionMetric(
        asOfPeriod: asOfPeriod,
        availability: ProductivityMetricAvailability.unavailable,
        explanation: 'No active tasks are available to calculate a rate.',
      );
    }

    final completed = tasks.where((task) => task.isCompleted).length;
    final pending = tasks.length - completed;
    final todayKey = AnalyticsPeriod.dateKeyFor(now);
    final overdue = tasks.where((task) {
      final dueDate = task.dueDate;
      return !task.isCompleted &&
          dueDate != null &&
          AnalyticsPeriod.dateKeyFor(dueDate).compareTo(todayKey) < 0;
    }).length;

    return CompletionMetric(
      asOfPeriod: asOfPeriod,
      availability: ProductivityMetricAvailability.available,
      explanation:
          'Rate = completed active tasks / all active tasks. Archived and '
          'deleted tasks are excluded; each recurring task record is counted '
          'once.',
      totalTasks: tasks.length,
      completedTasks: completed,
      pendingTasks: pending,
      overdueTasks: overdue,
      completionRate: completed / tasks.length,
    );
  }

  FocusMetric _calculateFocus(
    List<Task> tasks,
    List<Category> categories,
    AnalyticsPeriod asOfPeriod,
  ) {
    final completedTasks = tasks
        .where((task) => task.isCompleted)
        .toList(growable: false);
    if (completedTasks.isEmpty) {
      return FocusMetric(
        asOfPeriod: asOfPeriod,
        availability: ProductivityMetricAvailability.unavailable,
        explanation: 'No completed active tasks are available to distribute.',
      );
    }

    final categoryNames = {
      for (final category in categories) category.id: category.name,
    };
    final categoryCounts = <String?, int>{};
    final priorityCounts = <Priority, int>{};
    for (final task in completedTasks) {
      categoryCounts.update(
        task.categoryId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      priorityCounts.update(
        task.priority,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    final total = completedTasks.length;
    final categoryDistribution =
        categoryCounts.entries
            .map(
              (entry) => FocusCategoryDistribution(
                categoryId: entry.key,
                label: entry.key == null
                    ? 'Uncategorized'
                    : categoryNames[entry.key] ?? 'Unknown category',
                taskCount: entry.value,
                share: entry.value / total,
              ),
            )
            .toList()
          ..sort((first, second) {
            final byCount = second.taskCount.compareTo(first.taskCount);
            return byCount != 0 ? byCount : first.label.compareTo(second.label);
          });

    final priorityDistribution = Priority.values
        .where((priority) => priorityCounts.containsKey(priority))
        .map(
          (priority) => FocusPriorityDistribution(
            priority: priority,
            taskCount: priorityCounts[priority]!,
            share: priorityCounts[priority]! / total,
          ),
        )
        .toList(growable: false);

    return FocusMetric(
      asOfPeriod: asOfPeriod,
      availability: ProductivityMetricAvailability.available,
      explanation:
          'Distribution of currently completed active tasks. Historical '
          'category and priority data and time spent are not recorded.',
      completedTaskCount: total,
      categories: categoryDistribution,
      priorities: priorityDistribution,
    );
  }

  ProductivityTrendMetric _calculateTrend(
    InsightsPeriodResult periodResult,
    InsightsPeriodResult comparisonPeriodResult,
  ) {
    final current = periodResult.latestSnapshot;
    final previous = comparisonPeriodResult.latestSnapshot;
    if (current == null || previous == null) {
      return ProductivityTrendMetric(
        periodResult: periodResult,
        comparisonPeriodResult: comparisonPeriodResult,
        availability: ProductivityMetricAvailability.unavailable,
        unavailableReason:
            'A snapshot is required in both the selected period and the '
            'previous equivalent period.',
      );
    }
    if (current.metricsSchemaVersion != previous.metricsSchemaVersion) {
      return ProductivityTrendMetric(
        periodResult: periodResult,
        comparisonPeriodResult: comparisonPeriodResult,
        availability: ProductivityMetricAvailability.unavailable,
        unavailableReason:
            'The selected and comparison snapshots use different metric '
            'schema versions and cannot be compared safely.',
      );
    }

    return ProductivityTrendMetric(
      periodResult: periodResult,
      comparisonPeriodResult: comparisonPeriodResult,
      availability: ProductivityMetricAvailability.available,
    );
  }
}
