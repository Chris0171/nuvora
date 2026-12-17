import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/models/insight_recommendation.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

/// Five pending tasks avoids advice over a short list; three overdue or
/// same-category tasks indicates a cluster. Focus requires five completed
/// tasks with an 80% share. Trend changes need at least 10 percentage points
/// or three pending tasks, and complete snapshot coverage in both periods.
class InsightsRecommendationThresholds {
  InsightsRecommendationThresholds._();

  static const minimumPendingTasks = 5;
  static const minimumOverdueTasks = 3;
  static const minimumHighPriorityPendingTasks = 3;
  static const minimumPendingTasksInCategory = 3;
  static const minimumCompletedTasksForFocus = 5;
  static const dominantCategoryShare = 0.8;
  static const minimumOverdueReminders = 2;
  static const minimumUpcomingReminders = 3;
  static const minimumPendingTaskStateChange = 3;
  static const minimumCompletionRateChangePercentagePoints = 10.0;
  static const maximumRecommendations = 4;
}

class InsightsRecommendationEngine {
  const InsightsRecommendationEngine();

  InsightsRecommendations generate({
    required ProductivityMetrics metrics,
    required Iterable<Task> activeTasks,
    required Iterable<Category> categories,
    required Iterable<Reminder> reminders,
    required DateTime now,
  }) {
    final generatedAt = now;
    final selectedPeriod = metrics.selectedPeriod;
    final recommendations = <InsightRecommendation>[];
    final isCurrentPeriod = selectedPeriod.isCurrentPeriod(today: now);
    final tasks = activeTasks
        .where((task) => !task.archived && task.deletedAt == null)
        .toList(growable: false);
    final eligibleReminders = _eligibleReminders(reminders, tasks);
    final hasCurrentData = tasks.isNotEmpty || eligibleReminders.isNotEmpty;
    final hasCompleteComparison = _hasCompleteComparison(metrics.trends);

    if (isCurrentPeriod) {
      _addTaskRecommendations(
        recommendations,
        metrics: metrics,
        tasks: tasks,
        categories: categories.toList(growable: false),
        generatedAt: generatedAt,
      );
      _addReminderRecommendations(
        recommendations,
        reminders: eligibleReminders,
        now: now,
        generatedAt: generatedAt,
        period: selectedPeriod,
      );
    }

    if (hasCompleteComparison) {
      _addTrendRecommendation(
        recommendations,
        metrics: metrics,
        generatedAt: generatedAt,
      );
    }

    final uniqueRecommendations = {
      for (final recommendation in recommendations)
        recommendation.id: recommendation,
    }.values.toList()..sort(_compareRecommendations);
    final limitedRecommendations = uniqueRecommendations
        .take(InsightsRecommendationThresholds.maximumRecommendations)
        .toList(growable: false);
    final hasEnoughData =
        (isCurrentPeriod && hasCurrentData) || hasCompleteComparison;

    return InsightsRecommendations(
      period: selectedPeriod,
      generatedAt: generatedAt,
      state: limitedRecommendations.isNotEmpty
          ? InsightsRecommendationState.available
          : hasEnoughData
          ? InsightsRecommendationState.noRecommendations
          : InsightsRecommendationState.insufficientData,
      recommendations: limitedRecommendations,
    );
  }

  void _addTaskRecommendations(
    List<InsightRecommendation> output, {
    required ProductivityMetrics metrics,
    required List<Task> tasks,
    required List<Category> categories,
    required DateTime generatedAt,
  }) {
    final period = metrics.selectedPeriod;
    final pendingTasks = tasks.where((task) => !task.isCompleted).toList();
    final pendingCount = metrics.completion.pendingTasks;
    if (metrics.completion.isAvailable &&
        pendingCount != null &&
        pendingCount >= InsightsRecommendationThresholds.minimumPendingTasks) {
      output.add(
        _recommendation(
          id: 'tasks.pending_backlog',
          category: InsightRecommendationCategory.taskManagement,
          title: 'Review your pending tasks',
          explanation:
              'You have $pendingCount active tasks still pending. Consider '
              'reviewing and prioritizing the list.',
          priority: InsightRecommendationPriority.suggested,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: 'Pending active tasks',
              value: '$pendingCount of ${tasks.length}',
              source: 'Current active tasks',
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: 'Open Tasks',
        ),
      );
    }

    final overdueTasks = metrics.completion.overdueTasks;
    if (metrics.completion.isAvailable &&
        overdueTasks != null &&
        overdueTasks >= InsightsRecommendationThresholds.minimumOverdueTasks) {
      output.add(
        _recommendation(
          id: 'tasks.overdue',
          category: InsightRecommendationCategory.taskManagement,
          title: 'Review overdue tasks',
          explanation:
              'You have $overdueTasks active tasks past their due date. '
              'Review whether their dates still fit your plans.',
          priority: InsightRecommendationPriority.attention,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: 'Overdue active tasks',
              value: '$overdueTasks',
              source: 'Current active tasks and due dates',
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: 'Review Tasks',
        ),
      );
    }

    final highPriorityCount = pendingTasks
        .where(
          (task) =>
              task.priority == Priority.high ||
              task.priority == Priority.urgent,
        )
        .length;
    if (highPriorityCount >=
        InsightsRecommendationThresholds.minimumHighPriorityPendingTasks) {
      output.add(
        _recommendation(
          id: 'tasks.high_priority_pending',
          category: InsightRecommendationCategory.taskManagement,
          title: 'Check your high-priority task list',
          explanation:
              '$highPriorityCount active pending tasks are marked high or '
              'urgent. Review whether their priority labels still reflect '
              'what matters most.',
          priority: InsightRecommendationPriority.suggested,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: 'High or urgent pending tasks',
              value: '$highPriorityCount',
              source: 'Current active tasks',
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: 'Open Tasks',
        ),
      );
    }

    _addCategoryBacklogRecommendation(
      output,
      pendingTasks: pendingTasks,
      categories: categories,
      period: period,
      generatedAt: generatedAt,
    );

    final focus = metrics.focus;
    if (focus.isAvailable &&
        (focus.completedTaskCount ?? 0) >=
            InsightsRecommendationThresholds.minimumCompletedTasksForFocus &&
        focus.categories.isNotEmpty) {
      final dominantCategory = focus.categories.first;
      if (dominantCategory.share >=
          InsightsRecommendationThresholds.dominantCategoryShare) {
        final sharePercent = (dominantCategory.share * 100).round();
        output.add(
          _recommendation(
            id: 'focus.completed_category_concentration',
            category: InsightRecommendationCategory.focus,
            title: 'Your completed tasks are concentrated in one category',
            explanation:
                '$sharePercent% of your ${focus.completedTaskCount} currently '
                'completed active tasks are in ${dominantCategory.label}. '
                'This describes task distribution, not time spent or '
                'productivity.',
            priority: InsightRecommendationPriority.informational,
            period: period,
            generatedAt: generatedAt,
            evidence: [
              RecommendationEvidence(
                label: dominantCategory.label,
                value:
                    '${dominantCategory.taskCount} of '
                    '${focus.completedTaskCount} ($sharePercent%)',
                source: 'Current completed active tasks',
              ),
            ],
          ),
        );
      }
    }
  }

  void _addCategoryBacklogRecommendation(
    List<InsightRecommendation> output, {
    required List<Task> pendingTasks,
    required List<Category> categories,
    required AnalyticsPeriod period,
    required DateTime generatedAt,
  }) {
    if (pendingTasks.isEmpty) return;
    final categoryNames = {
      for (final category in categories) category.id: category.name,
    };
    final counts = <String?, int>{};
    for (final task in pendingTasks) {
      counts.update(task.categoryId, (count) => count + 1, ifAbsent: () => 1);
    }
    final topCategory = counts.entries.toList()
      ..sort((first, second) {
        final byCount = second.value.compareTo(first.value);
        if (byCount != 0) return byCount;
        return _categoryLabel(
          first.key,
          categoryNames,
        ).compareTo(_categoryLabel(second.key, categoryNames));
      });
    final leading = topCategory.first;
    if (leading.value <
        InsightsRecommendationThresholds.minimumPendingTasksInCategory) {
      return;
    }
    final label = _categoryLabel(leading.key, categoryNames);
    output.add(
      _recommendation(
        id: 'tasks.category_backlog',
        category: InsightRecommendationCategory.taskManagement,
        title: 'Review pending tasks in $label',
        explanation:
            '${leading.value} active pending tasks are in $label. '
            'Consider reviewing this category as a group.',
        priority: InsightRecommendationPriority.suggested,
        period: period,
        generatedAt: generatedAt,
        evidence: [
          RecommendationEvidence(
            label: 'Pending tasks in $label',
            value: '${leading.value}',
            source: 'Current active tasks by category',
          ),
        ],
        action: InsightRecommendationAction.tasks,
        actionLabel: 'Open Tasks',
      ),
    );
  }

  void _addReminderRecommendations(
    List<InsightRecommendation> output, {
    required List<Reminder> reminders,
    required DateTime now,
    required DateTime generatedAt,
    required AnalyticsPeriod period,
  }) {
    final localNow = now.toLocal();
    final overdue = reminders
        .where((reminder) => reminder.scheduledAt.toLocal().isBefore(localNow))
        .length;
    if (overdue >= InsightsRecommendationThresholds.minimumOverdueReminders) {
      output.add(
        _recommendation(
          id: 'reminders.overdue',
          category: InsightRecommendationCategory.reminders,
          title: 'Review past-due reminders',
          explanation:
              '$overdue active reminders are scheduled in the past. '
              'Check whether they are still needed; a past time does not '
              'indicate whether a reminder was acted on.',
          priority: InsightRecommendationPriority.attention,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: 'Active reminders scheduled in the past',
              value: '$overdue',
              source: 'Current active reminders',
            ),
          ],
          action: InsightRecommendationAction.calendar,
          actionLabel: 'Open Calendar',
        ),
      );
    }

    final endOfWindow = DateTime(
      localNow.year,
      localNow.month,
      localNow.day + 7,
    );
    final upcoming = reminders.where((reminder) {
      final scheduledAt = reminder.scheduledAt.toLocal();
      return !scheduledAt.isBefore(localNow) &&
          scheduledAt.isBefore(endOfWindow);
    }).length;
    if (upcoming >= InsightsRecommendationThresholds.minimumUpcomingReminders) {
      output.add(
        _recommendation(
          id: 'reminders.upcoming_cluster',
          category: InsightRecommendationCategory.reminders,
          title: 'Several reminders are coming up',
          explanation:
              '$upcoming active reminders are scheduled in the next seven '
              'days. Check your calendar to review what is coming up.',
          priority: InsightRecommendationPriority.informational,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: 'Active reminders in the next seven days',
              value: '$upcoming',
              source: 'Current active reminders and scheduled dates',
            ),
          ],
          action: InsightRecommendationAction.calendar,
          actionLabel: 'Open Calendar',
        ),
      );
    }
  }

  void _addTrendRecommendation(
    List<InsightRecommendation> output, {
    required ProductivityMetrics metrics,
    required DateTime generatedAt,
  }) {
    final trend = metrics.trends;
    final current = trend.periodResult.latestSnapshot!;
    final previous = trend.comparisonPeriodResult.latestSnapshot!;
    final rateChange = trend.completionRateChangePercentagePoints;
    final pendingChange = current.pendingTasks - previous.pendingTasks;
    final rateChanged =
        rateChange != null &&
        rateChange.abs() >=
            InsightsRecommendationThresholds
                .minimumCompletionRateChangePercentagePoints;
    final pendingChanged =
        pendingChange.abs() >=
        InsightsRecommendationThresholds.minimumPendingTaskStateChange;
    if (!rateChanged && !pendingChanged) return;

    final evidence = <RecommendationEvidence>[];
    final observations = <String>[];
    final negativeChange =
        (rateChanged && rateChange < 0) ||
        (pendingChanged && pendingChange > 0);
    if (rateChanged) {
      final direction = rateChange > 0 ? 'rose' : 'fell';
      observations.add(
        'The recorded completion rate $direction by '
        '${rateChange.abs().toStringAsFixed(1)} percentage points.',
      );
      evidence.add(
        RecommendationEvidence(
          label: 'Recorded completion rate',
          value:
              '${(current.completionRate * 100).round()}% vs '
              '${(previous.completionRate * 100).round()}%',
          source: 'Latest saved task-state snapshots',
        ),
      );
    }
    if (pendingChanged) {
      final direction = pendingChange > 0 ? 'rose' : 'fell';
      observations.add(
        'The recorded pending-task count $direction by '
        '${pendingChange.abs()}.',
      );
      evidence.add(
        RecommendationEvidence(
          label: 'Recorded pending-task count',
          value: '${current.pendingTasks} vs ${previous.pendingTasks}',
          source: 'Latest saved task-state snapshots',
        ),
      );
    }
    evidence
      ..add(
        RecommendationEvidence(
          label: 'Snapshot dates',
          value: '${current.periodDate} vs ${previous.periodDate}',
          source: 'Selected and previous equivalent periods',
        ),
      )
      ..add(
        RecommendationEvidence(
          label: 'Coverage',
          value:
              '${trend.periodResult.availableSnapshotCount}/'
              '${trend.periodResult.expectedSnapshotCount} vs '
              '${trend.comparisonPeriodResult.availableSnapshotCount}/'
              '${trend.comparisonPeriodResult.expectedSnapshotCount} days',
          source: 'Daily snapshots',
        ),
      );

    output.add(
      _recommendation(
        id: 'trends.task_state_change',
        category: InsightRecommendationCategory.productivityTrends,
        title: negativeChange
            ? 'Review the recorded task-state change'
            : 'Task-state snapshots changed',
        explanation:
            '${observations.join(' ')} These are differences between saved '
            'states, not task completion events; historical totals include '
            'archived tasks.',
        priority: negativeChange
            ? InsightRecommendationPriority.suggested
            : InsightRecommendationPriority.informational,
        period: metrics.selectedPeriod,
        generatedAt: generatedAt,
        evidence: evidence,
        action: negativeChange
            ? InsightRecommendationAction.tasks
            : InsightRecommendationAction.none,
        actionLabel: negativeChange ? 'Open Tasks' : null,
      ),
    );
  }

  List<Reminder> _eligibleReminders(
    Iterable<Reminder> reminders,
    List<Task> tasks,
  ) {
    final tasksById = {for (final task in tasks) task.id: task};
    return reminders
        .where((reminder) {
          if (!reminder.isActive ||
              reminder.archived ||
              reminder.deletedAt != null) {
            return false;
          }
          final relatedTask = tasksById[reminder.relatedItemId];
          return relatedTask == null ||
              relatedTask.repeatType == RepeatType.none;
        })
        .toList(growable: false);
  }

  bool _hasCompleteComparison(ProductivityTrendMetric trend) {
    return trend.isAvailable &&
        trend.periodResult.coverage == InsightsPeriodCoverage.complete &&
        trend.comparisonPeriodResult.coverage ==
            InsightsPeriodCoverage.complete;
  }

  InsightRecommendation _recommendation({
    required String id,
    required InsightRecommendationCategory category,
    required String title,
    required String explanation,
    required InsightRecommendationPriority priority,
    required AnalyticsPeriod period,
    required DateTime generatedAt,
    required List<RecommendationEvidence> evidence,
    InsightRecommendationAction action = InsightRecommendationAction.none,
    String? actionLabel,
  }) {
    return InsightRecommendation(
      id: id,
      category: category,
      title: title,
      explanation: explanation,
      priority: priority,
      period: period,
      generatedAt: generatedAt,
      evidence: evidence,
      action: action,
      actionLabel: actionLabel,
    );
  }

  String _categoryLabel(String? categoryId, Map<String, String> categoryNames) {
    if (categoryId == null) return 'Uncategorized';
    return categoryNames[categoryId] ?? 'Unknown category';
  }

  int _compareRecommendations(
    InsightRecommendation first,
    InsightRecommendation second,
  ) {
    final byPriority = _priorityRank(
      second.priority,
    ).compareTo(_priorityRank(first.priority));
    if (byPriority != 0) return byPriority;
    return first.id.compareTo(second.id);
  }

  int _priorityRank(InsightRecommendationPriority priority) {
    return switch (priority) {
      InsightRecommendationPriority.attention => 3,
      InsightRecommendationPriority.suggested => 2,
      InsightRecommendationPriority.informational => 1,
    };
  }
}
