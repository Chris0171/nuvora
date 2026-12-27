import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/models/insight_recommendation.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/l10n/generated/app_localizations_en.dart';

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
    AppLocalizations? localizations,
  }) {
    final strings = localizations ?? AppLocalizationsEn();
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
        strings: strings,
      );
      _addReminderRecommendations(
        recommendations,
        reminders: eligibleReminders,
        now: now,
        generatedAt: generatedAt,
        period: selectedPeriod,
        strings: strings,
      );
    }

    if (hasCompleteComparison) {
      _addTrendRecommendation(
        recommendations,
        metrics: metrics,
        generatedAt: generatedAt,
        strings: strings,
        localizedDates: localizations != null,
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
    required AppLocalizations strings,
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
          title: strings.insightsRecPendingTitle,
          explanation: strings.insightsRecPendingExplanation(pendingCount),
          priority: InsightRecommendationPriority.suggested,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: strings.insightsRecPendingEvidence,
              value: strings.insightsRecOfTotal(pendingCount, tasks.length),
              source: strings.insightsRecCurrentTasks,
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: strings.insightsRecOpenTasks,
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
          title: strings.insightsRecOverdueTitle,
          explanation: strings.insightsRecOverdueExplanation(overdueTasks),
          priority: InsightRecommendationPriority.attention,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: strings.insightsRecOverdueEvidence,
              value: NumberFormat.decimalPattern(
                strings.localeName,
              ).format(overdueTasks),
              source: strings.insightsRecTasksDueDates,
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: strings.insightsRecReviewTasks,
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
          title: strings.insightsRecHighTitle,
          explanation: strings.insightsRecHighExplanation(highPriorityCount),
          priority: InsightRecommendationPriority.suggested,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: strings.insightsRecHighEvidence,
              value: NumberFormat.decimalPattern(
                strings.localeName,
              ).format(highPriorityCount),
              source: strings.insightsRecCurrentTasks,
            ),
          ],
          action: InsightRecommendationAction.tasks,
          actionLabel: strings.insightsRecOpenTasks,
        ),
      );
    }

    _addCategoryBacklogRecommendation(
      output,
      pendingTasks: pendingTasks,
      categories: categories,
      period: period,
      generatedAt: generatedAt,
      strings: strings,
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
        final categoryNames = {
          for (final category in categories) category.id: category.name,
        };
        final label = _localizedCategoryLabel(
          dominantCategory.categoryId,
          categoryNames,
          strings,
        );
        output.add(
          _recommendation(
            id: 'focus.completed_category_concentration',
            category: InsightRecommendationCategory.focus,
            title: strings.insightsRecFocusTitle,
            explanation: strings.insightsRecFocusExplanation(
              sharePercent,
              focus.completedTaskCount!,
              label,
            ),
            priority: InsightRecommendationPriority.informational,
            period: period,
            generatedAt: generatedAt,
            evidence: [
              RecommendationEvidence(
                label: label,
                value: strings.insightsRecFocusValue(
                  dominantCategory.taskCount,
                  focus.completedTaskCount!,
                  sharePercent,
                ),
                source: strings.insightsRecCompletedTasks,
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
    required AppLocalizations strings,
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
    final label = _localizedCategoryLabel(leading.key, categoryNames, strings);
    output.add(
      _recommendation(
        id: 'tasks.category_backlog',
        category: InsightRecommendationCategory.taskManagement,
        title: strings.insightsRecCategoryTitle(label),
        explanation: strings.insightsRecCategoryExplanation(
          leading.value,
          label,
        ),
        priority: InsightRecommendationPriority.suggested,
        period: period,
        generatedAt: generatedAt,
        evidence: [
          RecommendationEvidence(
            label: strings.insightsRecCategoryEvidence(label),
            value: NumberFormat.decimalPattern(
              strings.localeName,
            ).format(leading.value),
            source: strings.insightsRecTasksByCategory,
          ),
        ],
        action: InsightRecommendationAction.tasks,
        actionLabel: strings.insightsRecOpenTasks,
      ),
    );
  }

  void _addReminderRecommendations(
    List<InsightRecommendation> output, {
    required List<Reminder> reminders,
    required DateTime now,
    required DateTime generatedAt,
    required AnalyticsPeriod period,
    required AppLocalizations strings,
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
          title: strings.insightsRecReminderOverdueTitle,
          explanation: strings.insightsRecReminderOverdueExplanation(overdue),
          priority: InsightRecommendationPriority.attention,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: strings.insightsRecReminderOverdueEvidence,
              value: NumberFormat.decimalPattern(
                strings.localeName,
              ).format(overdue),
              source: strings.insightsRecCurrentReminders,
            ),
          ],
          action: InsightRecommendationAction.calendar,
          actionLabel: strings.insightsRecOpenCalendar,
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
          title: strings.insightsRecUpcomingTitle,
          explanation: strings.insightsRecUpcomingExplanation(upcoming),
          priority: InsightRecommendationPriority.informational,
          period: period,
          generatedAt: generatedAt,
          evidence: [
            RecommendationEvidence(
              label: strings.insightsRecUpcomingEvidence,
              value: NumberFormat.decimalPattern(
                strings.localeName,
              ).format(upcoming),
              source: strings.insightsRecReminderDates,
            ),
          ],
          action: InsightRecommendationAction.calendar,
          actionLabel: strings.insightsRecOpenCalendar,
        ),
      );
    }
  }

  void _addTrendRecommendation(
    List<InsightRecommendation> output, {
    required ProductivityMetrics metrics,
    required DateTime generatedAt,
    required AppLocalizations strings,
    required bool localizedDates,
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
      final change = NumberFormat(
        '0.0',
        strings.localeName,
      ).format(rateChange.abs());
      observations.add(
        rateChange > 0
            ? strings.insightsRecRateRise(change)
            : strings.insightsRecRateFall(change),
      );
      evidence.add(
        RecommendationEvidence(
          label: strings.insightsRecRecordedRate,
          value: strings.insightsRecVersus(
            '${(current.completionRate * 100).round()}%',
            '${(previous.completionRate * 100).round()}%',
          ),
          source: strings.insightsRecLatestStates,
        ),
      );
    }
    if (pendingChanged) {
      observations.add(
        pendingChange > 0
            ? strings.insightsRecPendingRise(pendingChange.abs())
            : strings.insightsRecPendingFall(pendingChange.abs()),
      );
      evidence.add(
        RecommendationEvidence(
          label: strings.insightsRecRecordedPending,
          value: strings.insightsRecVersus(
            NumberFormat.decimalPattern(
              strings.localeName,
            ).format(current.pendingTasks),
            NumberFormat.decimalPattern(
              strings.localeName,
            ).format(previous.pendingTasks),
          ),
          source: strings.insightsRecLatestStates,
        ),
      );
    }
    evidence
      ..add(
        RecommendationEvidence(
          label: strings.insightsRecSnapshotDates,
          value: strings.insightsRecVersus(
            localizedDates
                ? DateFormat.yMMMd(
                    strings.localeName,
                  ).format(DateTime.parse(current.periodDate))
                : current.periodDate,
            localizedDates
                ? DateFormat.yMMMd(
                    strings.localeName,
                  ).format(DateTime.parse(previous.periodDate))
                : previous.periodDate,
          ),
          source: strings.insightsRecEquivalentPeriods,
        ),
      )
      ..add(
        RecommendationEvidence(
          label: strings.insightsRecCoverage,
          value: strings.insightsRecCoverageValue(
            '${trend.periodResult.availableSnapshotCount}/${trend.periodResult.expectedSnapshotCount}',
            '${trend.comparisonPeriodResult.availableSnapshotCount}/${trend.comparisonPeriodResult.expectedSnapshotCount}',
          ),
          source: strings.insightsRecDailySnapshots,
        ),
      );

    output.add(
      _recommendation(
        id: 'trends.task_state_change',
        category: InsightRecommendationCategory.productivityTrends,
        title: negativeChange
            ? strings.insightsRecTrendNegativeTitle
            : strings.insightsRecTrendTitle,
        explanation: strings.insightsRecTrendExplanation(
          observations.join(' '),
        ),
        priority: negativeChange
            ? InsightRecommendationPriority.suggested
            : InsightRecommendationPriority.informational,
        period: metrics.selectedPeriod,
        generatedAt: generatedAt,
        evidence: evidence,
        action: negativeChange
            ? InsightRecommendationAction.tasks
            : InsightRecommendationAction.none,
        actionLabel: negativeChange ? strings.insightsRecOpenTasks : null,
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

  String _localizedCategoryLabel(
    String? categoryId,
    Map<String, String> categoryNames,
    AppLocalizations strings,
  ) {
    if (categoryId == null) return strings.insightsUncategorized;
    return categoryNames[categoryId] ?? strings.insightsUnknownCategory;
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
