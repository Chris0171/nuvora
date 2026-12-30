// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get onboardingWelcomeTitle => 'Welcome to Nuvora';

  @override
  String get onboardingWelcomeDescription =>
      'Build calm momentum every day with a workspace designed for focus, clarity, and progress.';

  @override
  String get onboardingOrganizeTitle => 'Organize your life';

  @override
  String get onboardingOrganizeDescription =>
      'Manage tasks and capture notes in one place so your priorities stay clear and actionable.';

  @override
  String get onboardingInsightsTitle => 'Track your productivity';

  @override
  String get onboardingInsightsDescription =>
      'See your focus trends, completion rhythm, and progress signals in a clean premium dashboard.';

  @override
  String get onboardingTasksDescription =>
      'Prioritize your day with clarity and rhythm.';

  @override
  String get onboardingNotesDescription =>
      'Capture ideas before they disappear.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingStart => 'Start';

  @override
  String onboardingPageProgress(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get onboardingGoalTitle => 'Your goal';

  @override
  String get onboardingGoalOptional =>
      'Optional. Choose what you would like to achieve.';

  @override
  String get onboardingGoalOrganizeTasks => 'Organize my tasks';

  @override
  String get onboardingGoalProductivity => 'Improve my productivity';

  @override
  String get onboardingGoalHabits => 'Build organization habits';

  @override
  String get onboardingGoalReminders => 'Manage my reminders';

  @override
  String get onboardingGoalWorkStudy => 'Organize work or study';

  @override
  String get onboardingGoalOverview => 'See an overview of my activities';

  @override
  String get onboardingGoalOther => 'Other';

  @override
  String get onboardingGoalDescription => 'Describe your goal (optional)';

  @override
  String get onboardingGoalSaveDescription => 'Save goal description';

  @override
  String onboardingGoalTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count characters',
      one: '$count character',
    );
    return 'Use at most $_temp0.';
  }

  @override
  String get onboardingGoalLoading => 'Loading goal';

  @override
  String get onboardingGoalLoadError => 'Could not load your goal.';

  @override
  String get onboardingGoalSaveError => 'Could not save your goal.';

  @override
  String get onboardingFirstTaskTitle => 'Start with one task';

  @override
  String get onboardingFirstTaskDescription =>
      'Welcome to Nuvora. Add one task to keep your next step clear and easy to find.';

  @override
  String get onboardingCreateFirstTask => 'Create my first task';

  @override
  String get onboardingSkipForNow => 'Skip for now';

  @override
  String get onboardingTaskRecoveryError =>
      'Could not recover the task. Please try again.';

  @override
  String get onboardingFirstReminderBack => 'Back to first task';

  @override
  String get onboardingReminderReady => 'Your reminder is ready';

  @override
  String get onboardingReminderTitle => 'Remember what matters';

  @override
  String get onboardingReminderReadyDescription =>
      'Your reminder is saved. Finish setup to continue.';

  @override
  String get onboardingReminderDescription =>
      'Create a reminder for a task or activity. Notifications can help you remember at the right time.';

  @override
  String get onboardingNotificationsDisabled =>
      'Notifications are off in Settings. You can still save reminders.';

  @override
  String get onboardingPermissionChecking =>
      'Checking notification permission...';

  @override
  String get onboardingPermissionCheckError =>
      'Could not check notification permission. You can still save reminders.';

  @override
  String get onboardingPermissionRetry => 'Retry permission check';

  @override
  String get onboardingPermissionGranted => 'Device notifications are allowed.';

  @override
  String get onboardingPermissionUnsupported =>
      'Notifications are unavailable on this device.';

  @override
  String get onboardingPermissionBlocked =>
      'Device notifications are blocked. Check device settings to enable them.';

  @override
  String get onboardingPermissionDenied =>
      'Device notifications are denied. You can still save reminders.';

  @override
  String get onboardingPermissionPrompt =>
      'Allow device notifications to receive reminder alerts. You can save reminders without permission.';

  @override
  String get onboardingPermissionAllow => 'Allow notifications';

  @override
  String get onboardingPermissionNotGranted =>
      'Permission not granted. You can still save reminders.';

  @override
  String get onboardingPermissionRequestError =>
      'Could not request permission. You can still save reminders.';

  @override
  String get onboardingFutureRemindersOnly =>
      'Only active reminders set for a future time can send alerts.';

  @override
  String get onboardingTasksLoading => 'Loading tasks...';

  @override
  String get onboardingTasksLoadError =>
      'Could not load tasks. You can create a standalone reminder.';

  @override
  String get onboardingTasksRetry => 'Retry tasks';

  @override
  String get onboardingNoTaskNeeded =>
      'No task needed: create a standalone reminder.';

  @override
  String get onboardingLinkTask => 'Link a task (optional)';

  @override
  String get onboardingLinkTaskHint =>
      'For a linked task, select Task as the reminder type.';

  @override
  String get onboardingNoLinkedTask => 'No linked task';

  @override
  String get onboardingCreateFirstReminder => 'Create my first reminder';

  @override
  String get onboardingSkipReminder => 'Skip reminder';

  @override
  String get onboardingFinishSetup => 'Finish setup';

  @override
  String get onboardingReminderScheduleError =>
      'Reminder saved, but some notifications could not be scheduled. Try again later.';

  @override
  String get onboardingReminderRecoveryError =>
      'Could not recover the reminder. Please try again.';

  @override
  String get onboardingProgressSaveError =>
      'Could not save progress. Please try again.';

  @override
  String get onboardingRecoveryLoading => 'Recovering onboarding';

  @override
  String get onboardingRecoveryError => 'Could not recover onboarding.';

  @override
  String get insightsRecPendingTitle => 'Review your pending tasks';

  @override
  String insightsRecPendingExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active tasks still pending',
      one: '$countString active task still pending',
    );
    return 'You have $_temp0. Consider reviewing and prioritizing the list.';
  }

  @override
  String get insightsRecPendingEvidence => 'Pending active tasks';

  @override
  String get insightsRecCurrentTasks => 'Current active tasks';

  @override
  String insightsRecOfTotal(int count, int total) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$countString of $totalString';
  }

  @override
  String get insightsRecOpenTasks => 'Open Tasks';

  @override
  String get insightsRecOverdueTitle => 'Review overdue tasks';

  @override
  String insightsRecOverdueExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active tasks past their due date',
      one: '$countString active task past its due date',
    );
    return 'You have $_temp0. Review whether their dates still fit your plans.';
  }

  @override
  String get insightsRecOverdueEvidence => 'Overdue active tasks';

  @override
  String get insightsRecTasksDueDates => 'Current active tasks and due dates';

  @override
  String get insightsRecReviewTasks => 'Review Tasks';

  @override
  String get insightsRecHighTitle => 'Check your high-priority task list';

  @override
  String insightsRecHighExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active pending tasks are marked',
      one: '$countString active pending task is marked',
    );
    return '$_temp0 high or urgent. Review whether their priority labels still reflect what matters most.';
  }

  @override
  String get insightsRecHighEvidence => 'High or urgent pending tasks';

  @override
  String get insightsRecFocusTitle =>
      'Your completed tasks are concentrated in one category';

  @override
  String insightsRecFocusExplanation(int share, int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$share% of your $countString currently completed active tasks are in $category. This describes task distribution, not time spent or productivity.';
  }

  @override
  String insightsRecFocusValue(int count, int total, int share) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$countString of $totalString ($share%)';
  }

  @override
  String get insightsRecCompletedTasks => 'Current completed active tasks';

  @override
  String insightsRecCategoryTitle(String category) {
    return 'Review pending tasks in $category';
  }

  @override
  String insightsRecCategoryExplanation(int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active pending tasks are',
      one: '$countString active pending task is',
    );
    return '$_temp0 in $category. Consider reviewing this category as a group.';
  }

  @override
  String insightsRecCategoryEvidence(String category) {
    return 'Pending tasks in $category';
  }

  @override
  String get insightsRecTasksByCategory => 'Current active tasks by category';

  @override
  String get insightsRecReminderOverdueTitle => 'Review past-due reminders';

  @override
  String insightsRecReminderOverdueExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active reminders are scheduled',
      one: '$countString active reminder is scheduled',
    );
    return '$_temp0 in the past. Check whether they are still needed; a past time does not indicate whether a reminder was acted on.';
  }

  @override
  String get insightsRecReminderOverdueEvidence =>
      'Active reminders scheduled in the past';

  @override
  String get insightsRecCurrentReminders => 'Current active reminders';

  @override
  String get insightsRecOpenCalendar => 'Open Calendar';

  @override
  String get insightsRecUpcomingTitle => 'Several reminders are coming up';

  @override
  String insightsRecUpcomingExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active reminders are scheduled',
      one: '$countString active reminder is scheduled',
    );
    return '$_temp0 in the next seven days. Check your calendar to review what is coming up.';
  }

  @override
  String get insightsRecUpcomingEvidence =>
      'Active reminders in the next seven days';

  @override
  String get insightsRecReminderDates =>
      'Current active reminders and scheduled dates';

  @override
  String insightsRecRateRise(String value) {
    return 'The recorded completion rate rose by $value percentage points.';
  }

  @override
  String insightsRecRateFall(String value) {
    return 'The recorded completion rate fell by $value percentage points.';
  }

  @override
  String insightsRecPendingRise(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'The recorded pending-task count rose by $countString.';
  }

  @override
  String insightsRecPendingFall(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'The recorded pending-task count fell by $countString.';
  }

  @override
  String get insightsRecRecordedRate => 'Recorded completion rate';

  @override
  String get insightsRecRecordedPending => 'Recorded pending-task count';

  @override
  String get insightsRecLatestStates => 'Latest saved task-state snapshots';

  @override
  String insightsRecVersus(String current, String previous) {
    return '$current vs $previous';
  }

  @override
  String get insightsRecSnapshotDates => 'Snapshot dates';

  @override
  String get insightsRecEquivalentPeriods =>
      'Selected and previous equivalent periods';

  @override
  String get insightsRecCoverage => 'Coverage';

  @override
  String insightsRecCoverageValue(String current, String previous) {
    return '$current vs $previous days';
  }

  @override
  String get insightsRecDailySnapshots => 'Daily snapshots';

  @override
  String get insightsRecTrendNegativeTitle =>
      'Review the recorded task-state change';

  @override
  String get insightsRecTrendTitle => 'Task-state snapshots changed';

  @override
  String insightsRecTrendExplanation(String observations) {
    return '$observations These are differences between saved states, not task completion events; historical totals include archived tasks.';
  }

  @override
  String get insightsCharts => 'Insights charts';

  @override
  String get insightsChartNoSnapshots =>
      'No snapshots recorded for this period.';

  @override
  String get insightsChartsIntro =>
      'Charts use recorded snapshots and current task distributions. Missing snapshots are omitted, not treated as zero activity.';

  @override
  String get insightsChartsLoading => 'Loading Insights charts';

  @override
  String get insightsChartsError => 'Could not load chart data.';

  @override
  String insightsChartCompletionTitle(String period) {
    return 'Recorded completion state · $period';
  }

  @override
  String get insightsChartNoTasks =>
      'Snapshots contain no tasks; completion percentages cannot be charted.';

  @override
  String get insightsChartRateScale => 'Completion rate · 0–100%';

  @override
  String get insightsChartSnapshotDisclaimer =>
      'Each bar is a saved task state, not tasks completed on that date. Snapshot task totals include archived tasks; days without a snapshot are omitted.';

  @override
  String insightsChartSnapshotDetails(
    String date,
    int completed,
    int pending,
    int total,
    String rate,
  ) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$date: $completedString completed, $pendingString pending, $totalString total; $rate';
  }

  @override
  String get insightsChartRateUnavailable => 'rate unavailable';

  @override
  String insightsChartRateValue(int percent) {
    return '$percent% completion rate';
  }

  @override
  String get insightsChartRateShort => 'Rate n/a';

  @override
  String get insightsChartNoDenominator =>
      'No task denominator; rate not charted.';

  @override
  String insightsChartTaskCounts(int completed, int pending, int total) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Completed $completedString · Pending $pendingString · Total $totalString';
  }

  @override
  String get insightsChartFocus =>
      'Focus distribution · current completed tasks';

  @override
  String get insightsChartFocusDisclaimer =>
      'Bars show task share, not time spent. Historical category and priority data are not stored.';

  @override
  String insightsChartDistributionDetails(
    String label,
    int count,
    int percent,
  ) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString completed tasks',
      one: '$countString completed task',
    );
    return '$label: $_temp0, $percent%';
  }

  @override
  String get insightsChartComparison => 'Recorded completion-rate comparison';

  @override
  String insightsChartPreviousCoverage(int available, int expected) {
    return 'Previous period snapshots: $available/$expected.';
  }

  @override
  String get insightsChartEmptyComparison =>
      'Completion-rate comparison is unavailable because at least one snapshot has no task denominator.';

  @override
  String get insightsChartComparisonScale =>
      'Same 0–100% scale · latest snapshot in each period';

  @override
  String insightsChartSelectedPeriod(String period) {
    return 'Selected · $period';
  }

  @override
  String insightsChartPreviousPeriod(String period) {
    return 'Previous · $period';
  }

  @override
  String get insightsChartComparisonDisclaimer =>
      'This compares recorded task states, not completions during either period. Snapshot task totals include archived tasks.';

  @override
  String insightsChartTrendDetails(
    String label,
    String date,
    int completed,
    int total,
    int percent,
  ) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$label, latest snapshot $date: $completedString of $totalString tasks, $percent%';
  }

  @override
  String get insightsChartConsistencyStreaks => 'Consistency and streaks';

  @override
  String insightsChartSelectedCoverage(int available, int expected) {
    return 'Selected-period snapshots: $available/$expected. Coverage does not confirm activity.';
  }

  @override
  String get insightsChartNoActivity =>
      'No activity chart is drawn until reliable completion dates are recorded.';

  @override
  String insightsChartNotCharted(String title) {
    return '$title · not charted';
  }

  @override
  String insightsChartCoverage(
    String start,
    String end,
    int available,
    int expected,
  ) {
    return '$start – $end · $available/$expected snapshots.';
  }

  @override
  String get insightsMetrics => 'Productivity metrics';

  @override
  String get insightsMetricsIntro =>
      'Current task metrics use active tasks. Trends compare saved states, not activity events. Notes and reminders are not treated as proof of completed work.';

  @override
  String get insightsMetricsLoading => 'Loading productivity metrics';

  @override
  String get insightsMetricsError => 'Could not load productivity metrics.';

  @override
  String get insightsConsistency => 'Consistency';

  @override
  String get insightsStreak => 'Streak';

  @override
  String get insightsStreaks => 'Streaks';

  @override
  String get insightsConsistencyExplanation =>
      'Unavailable: tasks have no reliable completion timestamp or daily completion events. The update timestamp also changes when a task is edited; snapshot coverage is not proof of activity.';

  @override
  String get insightsStreakExplanation =>
      'Unavailable: snapshots record task state, not confirmed completion dates. A missing snapshot cannot confirm an inactive day or safely extend a streak.';

  @override
  String get insightsCompletionTitle => 'Completion · current active tasks';

  @override
  String get insightsCompletionExplanation =>
      'Rate = completed active tasks / all active tasks. Archived and deleted tasks are excluded; each recurring task record is counted once.';

  @override
  String get insightsCompletionEmpty =>
      'No active tasks are available to calculate a rate.';

  @override
  String get insightsCompletedTotal => 'Completed / total';

  @override
  String get insightsPendingOverdue => 'Pending · overdue';

  @override
  String insightsRecordedCoverage(int recorded, int expected) {
    String _temp0 = intl.Intl.pluralLogic(
      expected,
      locale: localeName,
      other: '$expected days',
      one: '$expected day',
    );
    return 'Snapshots recorded: $recorded of $_temp0. This is coverage, not activity.';
  }

  @override
  String get insightsFocusTitle => 'Focus · current distribution';

  @override
  String get insightsFocusEmpty =>
      'No completed active tasks are available to distribute.';

  @override
  String get insightsFocusExplanation =>
      'Distribution of currently completed active tasks. Historical category and priority data and time spent are not recorded.';

  @override
  String insightsCompletedActiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString completed active tasks',
      one: '$countString completed active task',
    );
    return '$_temp0';
  }

  @override
  String get insightsByCategory => 'By category';

  @override
  String get insightsByPriority => 'By priority';

  @override
  String get insightsUncategorized => 'Uncategorized';

  @override
  String get insightsUnknownCategory => 'Unknown category';

  @override
  String insightsTrendsTitle(String period) {
    return 'Trends · $period';
  }

  @override
  String get insightsDaily => 'daily';

  @override
  String get insightsWeekly => 'weekly';

  @override
  String get insightsMonthly => 'monthly';

  @override
  String get insightsYearly => 'yearly';

  @override
  String get insightsTaskTotalsComparison => 'Task totals (current · previous)';

  @override
  String get insightsCompletedStateChange => 'Completed-task state change';

  @override
  String get insightsRateChange => 'Completion-rate change';

  @override
  String get insightsEmptySnapshotRate => 'n/a (empty task snapshot)';

  @override
  String insightsPercentagePoints(String value) {
    return '$value pp';
  }

  @override
  String insightsLatestSnapshots(String current, String previous) {
    return 'Latest snapshots: $current vs $previous.';
  }

  @override
  String insightsComparisonCoverage(String current, String previous) {
    return 'Coverage: $current vs $previous days.';
  }

  @override
  String get insightsTrendDisclaimer =>
      'State differences are not completion events. Historical task snapshots include archived tasks; relative change is unavailable when the previous value is zero. Notes and reminders are not treated as completed work.';

  @override
  String get insightsTrendMissingSnapshot =>
      'A snapshot is required in both the selected period and the previous equivalent period.';

  @override
  String get insightsTrendSchemaMismatch =>
      'The selected and comparison snapshots use different metric schema versions and cannot be compared safely.';

  @override
  String get insightsTrendUnavailable => 'A safe comparison is not available.';

  @override
  String get insightsShortUnavailable => 'n/a';

  @override
  String get insightsRecommendations => 'Recommendations';

  @override
  String get insightsRecommendationsIntro =>
      'Current task and reminder records are used when the selected period includes today. Historical comparisons use saved snapshots.';

  @override
  String get insightsRecommendationsLoading => 'Loading recommendations';

  @override
  String insightsRecommendationsThresholds(
    int pending,
    int overdue,
    int high,
    int category,
    int pastReminders,
    int upcoming,
    int share,
    int completed,
    int points,
    int change,
  ) {
    return 'Rules use minimum evidence: $pending pending tasks, $overdue overdue tasks, $high high/urgent tasks, $category tasks in one category, $pastReminders overdue or $upcoming upcoming reminders, or $share% of $completed completed tasks in one category. Trends require complete snapshot coverage and changes of at least $points percentage points or $change pending tasks. Consistency and streaks are withheld because task completion dates are not recorded; note timestamps are not treated as proof of work.';
  }

  @override
  String get insightsRecommendationsInsufficientCurrent =>
      'There is not enough current task or reminder data to suggest an action.';

  @override
  String get insightsRecommendationsInsufficientHistory =>
      'Historical snapshots do not provide complete coverage for a reliable comparison.';

  @override
  String get insightsRecommendationsNone =>
      'No patterns crossed the recommendation thresholds for this period.';

  @override
  String get insightsRecommendationsError => 'Could not load recommendations.';

  @override
  String get insightsRecommendationTaskManagement => 'Task management';

  @override
  String get insightsRecommendationConsistency => 'Consistency';

  @override
  String get insightsRecommendationFocus => 'Focus';

  @override
  String get insightsRecommendationReminders => 'Reminders';

  @override
  String get insightsRecommendationTrends => 'Productivity trends';

  @override
  String get insightsRecommendationAttention => 'Attention';

  @override
  String get insightsRecommendationSuggested => 'Suggested';

  @override
  String get insightsRecommendationInformational => 'For information';

  @override
  String get calendarPlanning => 'Planning';

  @override
  String get calendarPrevious => 'Previous period';

  @override
  String get calendarNext => 'Next period';

  @override
  String get calendarDay => 'Day';

  @override
  String get calendarWeek => 'Week';

  @override
  String get calendarMonth => 'Month';

  @override
  String calendarTasksFor(String date) {
    return 'Tasks for $date';
  }

  @override
  String calendarRemindersFor(String date) {
    return 'Reminders on $date';
  }

  @override
  String get calendarNoTasksDay => 'No tasks due on this day';

  @override
  String get calendarNoRemindersDay => 'No reminders scheduled on this day';

  @override
  String get calendarTasksWeek => 'Tasks this week';

  @override
  String get calendarNoTasksWeek => 'No tasks due this week';

  @override
  String get calendarRemindersWeek => 'Reminders this week';

  @override
  String get calendarNoRemindersWeek => 'No reminders scheduled this week';

  @override
  String calendarTaskCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tasks',
      one: '$countString task',
    );
    return '$_temp0';
  }

  @override
  String calendarReminderCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString reminders',
      one: '$countString reminder',
    );
    return '$_temp0';
  }

  @override
  String get calendarDailyPlan => 'Daily plan';

  @override
  String get calendarAddTask => 'Add task';

  @override
  String get calendarAddReminder => 'Add reminder';

  @override
  String get calendarEmptyDay => 'Nothing planned for this day yet';

  @override
  String calendarReminderSemantics(String title, String time, String status) {
    return 'Reminder: $title, $time, $status';
  }

  @override
  String calendarDeactivate(String title) {
    return 'Deactivate $title';
  }

  @override
  String calendarActivate(String title) {
    return 'Activate $title';
  }

  @override
  String calendarMarkPending(String title) {
    return 'Mark $title as pending';
  }

  @override
  String get calendarLoadTasksError => 'Could not load tasks.';

  @override
  String get calendarLoadRemindersError => 'Could not load reminders.';

  @override
  String get calendarTryAgain => 'Try again';

  @override
  String get insightsHistorical => 'Historical snapshots';

  @override
  String get insightsYear => 'Year';

  @override
  String insightsPreviousPeriod(String period) {
    return 'Previous $period';
  }

  @override
  String insightsNextPeriod(String period) {
    return 'Next $period';
  }

  @override
  String insightsCurrentPeriod(String period) {
    return 'Current $period';
  }

  @override
  String get insightsLoadingHistory => 'Loading historical insights';

  @override
  String get insightsNoSnapshots => 'No snapshots recorded for this period.';

  @override
  String get insightsPartialData => 'Partial data';

  @override
  String get insightsCompleteCoverage => 'Complete daily coverage';

  @override
  String insightsSnapshotCoverage(int expected, int available) {
    final intl.NumberFormat expectedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String expectedString = expectedNumberFormat.format(expected);
    final intl.NumberFormat availableNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String availableString = availableNumberFormat.format(available);

    String _temp0 = intl.Intl.pluralLogic(
      expected,
      locale: localeName,
      other: '$availableString of $expectedString days with snapshots.',
      one: '$availableString of $expectedString day with snapshots.',
    );
    return '$_temp0';
  }

  @override
  String insightsLatestState(String date) {
    return 'Latest recorded state · $date';
  }

  @override
  String get insightsCompletedTasks => 'Completed tasks';

  @override
  String get insightsPendingTasks => 'Pending tasks';

  @override
  String get insightsCompletionRate => 'Completion rate';

  @override
  String get insightsNotAvailable => 'Not available';

  @override
  String get insightsProductivityScore => 'Productivity score';

  @override
  String get insightsActiveReminders => 'Active reminders';

  @override
  String get insightsLatestOnly =>
      'Showing the last snapshot in this period; metrics are not summed.';

  @override
  String get insightsTaskStateDisclaimer =>
      'Task totals include archived tasks and describe saved state, not completions during this period.';

  @override
  String get insightsSnapshotsError =>
      'Could not load snapshots for this period.';

  @override
  String get insightsLoadError => 'Could not load insights';

  @override
  String insightsLoadSources(String sources) {
    return 'Could not load $sources.';
  }

  @override
  String insightsSourcesAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String get insightsSourceTasks => 'tasks';

  @override
  String get insightsSourceNotes => 'notes';

  @override
  String get insightsSourceReminders => 'reminders';

  @override
  String get insightsSourceAnalytics => 'analytics data';

  @override
  String get insightsLoading => 'Loading insights...';

  @override
  String get insightsIntro =>
      'A modern snapshot of your execution rhythm and knowledge flow.';

  @override
  String insightsSignals(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tracked signals',
      one: '$countString tracked signal',
    );
    return '$_temp0';
  }

  @override
  String get insightsCurrentOverview => 'Current overview';

  @override
  String get insightsJourneyStart => 'Your productivity journey starts here';

  @override
  String get insightsJourneyHint =>
      'Create tasks and notes to unlock premium progress insights.';

  @override
  String get insightsGenerateFirst => 'Generate first insights';

  @override
  String get insightsScoreBasis =>
      'Based on saved task totals (including archived tasks) and note totals.';

  @override
  String get insightsScoreEmpty =>
      'Complete a few tasks to unlock your score trend.';

  @override
  String get insightsCurrentTotals =>
      'Current totals · includes archived tasks';

  @override
  String get insightsSummary => 'Insights Summary';

  @override
  String get insightsCompletionArchived =>
      'Completion rate (includes archived tasks)';

  @override
  String get insightsNotesThisWeek => 'Notes created this week';

  @override
  String get insightsNoCompletionDates =>
      'Task completion dates are not recorded, so historical state changes are not treated as completion events.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get spanish => 'Español';

  @override
  String get english => 'English';

  @override
  String get languageTranslationNote =>
      'Translation of other screens is pending.';

  @override
  String get languageSaveError =>
      'Could not save the language. Please try again.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSubtitle =>
      'Choose a theme and accent color for Nuvora.';

  @override
  String get appearanceTheme => 'Theme';

  @override
  String get appearanceThemeSystem => 'System';

  @override
  String get appearanceThemeLight => 'Light';

  @override
  String get appearanceThemeDark => 'Dark';

  @override
  String get appearanceThemeUnavailable => 'Theme preference is unavailable.';

  @override
  String get appearanceThemeRetry => 'Retry theme';

  @override
  String get appearanceThemeSaveError => 'Could not save theme preference.';

  @override
  String get appearanceAccent => 'Accent color';

  @override
  String get appearanceAccentIndigo => 'Indigo';

  @override
  String get appearanceAccentBlue => 'Blue';

  @override
  String get appearanceAccentTeal => 'Teal';

  @override
  String get appearanceAccentViolet => 'Violet';

  @override
  String get appearanceAccentRose => 'Rose';

  @override
  String get appearanceAccentUnavailable => 'Accent color is unavailable.';

  @override
  String get appearanceAccentRetry => 'Retry accent color';

  @override
  String get appearanceAccentSaveError => 'Could not save accent color.';

  @override
  String get appearanceThemePreference => 'Theme preference';

  @override
  String get taskNew => 'New Task';

  @override
  String get taskTitleHint => 'Enter task title';

  @override
  String get taskDescriptionHint => 'Add task details';

  @override
  String get taskRepeat => 'Repeat';

  @override
  String get taskRepeatNone => 'No repeat';

  @override
  String get taskRepeatDaily => 'Daily';

  @override
  String get taskRepeatWeekly => 'Weekly';

  @override
  String get taskRepeatMonthly => 'Monthly';

  @override
  String get taskCategory => 'Category';

  @override
  String get taskNoCategory => 'No category';

  @override
  String get taskCreateCategory => 'Create category';

  @override
  String get taskCategoryName => 'Category name';

  @override
  String get taskCategoryNameRequired => 'Category name is required';

  @override
  String get taskCreateCategoryError => 'Could not create category';

  @override
  String get taskDueDate => 'Due date';

  @override
  String get taskSelectDueDate => 'Select due date';

  @override
  String get taskSelectDate => 'Select date';

  @override
  String get taskChangeDate => 'Change';

  @override
  String get taskRemoveDueDate => 'Remove due date';

  @override
  String get taskStaleCategory => 'Data changed. Select the category again.';

  @override
  String get taskSaveError => 'Could not save task';

  @override
  String get taskPriority => 'Priority';

  @override
  String taskPriorityValue(String priority) {
    return 'Priority: $priority';
  }

  @override
  String taskCreatedAt(String date) {
    return 'Created: $date';
  }

  @override
  String taskUpdatedAt(String date) {
    return 'Updated: $date';
  }

  @override
  String get taskStale => 'Data changed. Open the task again.';

  @override
  String get taskUpdateError => 'Could not update task';

  @override
  String get taskUpdated => 'Task updated';

  @override
  String get taskArchived => 'Task archived';

  @override
  String get taskUnarchived => 'Task unarchived';

  @override
  String get taskArchiveError => 'Could not archive task';

  @override
  String get taskUnarchiveError => 'Could not unarchive task';

  @override
  String get taskEdit => 'Edit Task';

  @override
  String get taskDetail => 'Task Detail';

  @override
  String get taskArchivedStatus => 'Archived task';

  @override
  String get taskNoDescription => 'No description';

  @override
  String get taskReminder => 'Reminder';

  @override
  String get taskArchive => 'Archive';

  @override
  String get taskUnarchive => 'Unarchive';

  @override
  String get taskEditAction => 'Edit';

  @override
  String get taskSaveChanges => 'Save changes';

  @override
  String get taskNoneArchived => 'No archived tasks';

  @override
  String get taskStartPlanning => 'Start planning your day';

  @override
  String get taskArchiveHint => 'Archive tasks to see them here';

  @override
  String get taskNoneYet => 'No tasks yet';

  @override
  String get taskArchiveReference =>
      'Archived tasks remain available for reference';

  @override
  String get taskCreateFirstDescription =>
      'Create your first task to get started';

  @override
  String get taskCreateFirst => 'Create your first task';

  @override
  String get taskNoMatch => 'No matching tasks';

  @override
  String get taskNoMatchDetail => 'No tasks match the selected filters';

  @override
  String get taskAdjustFilters =>
      'Adjust your filters or clear them to see tasks.';

  @override
  String taskCompletionToday(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString% complete today';
  }

  @override
  String get taskDailyScore => 'Daily completion score';

  @override
  String get taskMustDo => 'Must do now';

  @override
  String get taskNoUrgent => 'No urgent tasks right now';

  @override
  String get taskNoUpcoming => 'No upcoming tasks available';

  @override
  String get taskCompletedToday => 'Completed today';

  @override
  String get taskNoneCompleted => 'No completed tasks yet';

  @override
  String get taskLoadingArchived => 'Loading archived tasks...';

  @override
  String get taskLoadArchivedError => 'Error loading archived tasks';

  @override
  String get taskLoadError => 'Error loading tasks';

  @override
  String get taskActiveTasks => 'Active Tasks';

  @override
  String get taskDeleteTitle => 'Delete task?';

  @override
  String get taskDeleteMessage =>
      'This task will be removed from your task list. This action cannot be undone in the app.';

  @override
  String get taskDeleteError => 'Could not delete task';

  @override
  String get taskFilterTitle => 'Filter tasks';

  @override
  String get taskAllPriorities => 'All priorities';

  @override
  String get taskAllCategories => 'All categories';

  @override
  String get taskUncategorized => 'Uncategorized';

  @override
  String get taskCategoriesLoading => 'Loading categories...';

  @override
  String get taskCategoriesError => 'Could not load categories';

  @override
  String get taskPending => 'Pending';

  @override
  String get taskOverviewEmpty => 'No tasks yet. Start planning your day.';

  @override
  String taskOverviewCounts(int active, int completed) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    return '$activeString active • $completedString completed';
  }

  @override
  String get taskFocusPlan => 'Focus Plan';

  @override
  String get loadDataRetry => 'Please try again.';

  @override
  String get settingsIntro =>
      'Calm, polished controls for how Nuvora feels every day.';

  @override
  String get settingsWorkspaceProfile => 'Workspace profile';

  @override
  String get settingsProfileName => 'Nuvora User';

  @override
  String get settingsProfileDescription =>
      'Focused on clarity, planning, and steady progress.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAboutDescription =>
      'Product details and placeholders for public information.';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLicense => 'License';

  @override
  String get settingsPlaceholder => 'Placeholder';

  @override
  String get settingsDeveloper => 'Developer';

  @override
  String get settingsFocus => 'Focus';

  @override
  String get settingsProDescription =>
      'Premium planning tools designed for deeper clarity and momentum.';

  @override
  String get settingsProInsights => 'Advanced Insights';

  @override
  String get settingsProStatistics => 'Unlimited Statistics';

  @override
  String get settingsProPlanning => 'Smart Planning';

  @override
  String get settingsProCloud => 'Cloud Sync';

  @override
  String get settingsProAssistant => 'AI Assistant';

  @override
  String get settingsSavedPreferences => 'Saved preferences';

  @override
  String get settingsSavedPreferencesDescription =>
      'Stored on this device. Appearance can be changed above.';

  @override
  String get settingsPreferencesLoading =>
      'Loading preferences from this device.';

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String get settingsLoading => 'Loading';

  @override
  String get settingsPreferencesError =>
      'Could not load preferences from this device.';

  @override
  String get settingsDataManagement => 'Data Management';

  @override
  String get settingsDataDescription =>
      'Export tasks, categories, notes, reminders, preferences, and Analytics as JSON. Includes archived and soft-deleted items. Version 2 backups can be restored.';

  @override
  String get settingsExportReady =>
      'Export is ready. Choose where to save or share it.';

  @override
  String get settingsExportCanceled =>
      'Export canceled. Your data was not changed.';

  @override
  String get settingsExportUnsupported =>
      'Sharing files is not supported on this platform.';

  @override
  String get settingsExportError =>
      'Could not export your data. Please try again.';

  @override
  String get settingsExportPreparing => 'Preparing export...';

  @override
  String get settingsExport => 'Export data';

  @override
  String get settingsRestorePreparing => 'Preparing restore...';

  @override
  String get settingsRestore => 'Restore backup';

  @override
  String get settingsRestoreVersion =>
      'Only version 2 backups can be restored.';

  @override
  String settingsBackupInvalid(String path) {
    return 'Invalid or unsupported backup. Location: $path';
  }

  @override
  String get settingsRestoreTitle => 'Restore backup?';

  @override
  String get settingsRestoreWarning =>
      'This replaces your current data. This cannot be undone.';

  @override
  String settingsBackupExported(String date) {
    return 'Exported: $date';
  }

  @override
  String settingsBackupCount(String dataset, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$dataset: $countString';
  }

  @override
  String get settingsDatasetTasks => 'Tasks';

  @override
  String get settingsDatasetCategories => 'Categories';

  @override
  String get settingsDatasetNotes => 'Notes';

  @override
  String get settingsDatasetReminders => 'Reminders';

  @override
  String get settingsDatasetSettings => 'Settings';

  @override
  String get settingsDatasetAnalytics => 'Analytics';

  @override
  String get settingsRestoreDetails =>
      'Notification synchronization may remain pending. Another restore is blocked until it is verified. Backup files do not include an authenticity checksum.';

  @override
  String get settingsReplaceData => 'Replace data';

  @override
  String get settingsBackupReadError =>
      'Could not read the backup. Check that it is a valid UTF-8 JSON file.';

  @override
  String get settingsRestoreComplete => 'Data restored successfully.';

  @override
  String get settingsRestoreRefreshFailed =>
      'Data restored, but the app could not refresh. Restart Nuvora; notification sync is pending.';

  @override
  String get settingsRestorePending =>
      'Data restored. Notification synchronization is pending; another restore is blocked until verified.';

  @override
  String get settingsRestoreFailed =>
      'Restore failed. Your previous data was not replaced.';

  @override
  String get settingsRestoreUncertain =>
      'Restore outcome is uncertain. Restart Nuvora before using your data.';

  @override
  String settingsRestoreCleanupFailed(String message) {
    return '$message Temporary backup cleanup failed.';
  }

  @override
  String get settingsRestoreNeedsAttention =>
      'Restore needs attention. Restart Nuvora.';

  @override
  String get settingsRestoring => 'Restoring data';

  @override
  String get settingsLoadError => 'Could not load settings.';

  @override
  String get settingsLoadingLabel => 'Loading settings';

  @override
  String get taskPrioritySoon => 'Needs attention soon';

  @override
  String get taskPriorityLater => 'Can be done later';

  @override
  String get taskPriorityFlexible => 'Flexible';

  @override
  String get taskCompleteAction => 'Complete';

  @override
  String taskMarkIncompleteNamed(String title) {
    return 'Mark $title as incomplete';
  }

  @override
  String taskMarkCompletedNamed(String title) {
    return 'Mark $title as completed';
  }

  @override
  String taskArchiveNamed(String title) {
    return 'Archive task $title';
  }

  @override
  String taskUnarchiveNamed(String title) {
    return 'Unarchive task $title';
  }

  @override
  String taskDeleteNamed(String title) {
    return 'Delete task $title';
  }

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get notificationChannelDescription =>
      'Notifications for Nuvora reminders and tasks';

  @override
  String get settingsNotificationsDescription =>
      'Control Nuvora notifications separately from device permissions.';

  @override
  String get settingsNotificationsLoadError =>
      'Could not load notification preferences.';

  @override
  String get settingsNotificationsInApp => 'Notifications in Nuvora';

  @override
  String get settingsNotificationsAllowed => 'Scheduled reminders are allowed.';

  @override
  String get settingsNotificationsPaused => 'Scheduled reminders are paused.';

  @override
  String get settingsPermission => 'Device permission';

  @override
  String get settingsPermissionChecking => 'Checking permission...';

  @override
  String get settingsPermissionCheckError =>
      'Could not check notification permission.';

  @override
  String get settingsPermissionGranted => 'Granted';

  @override
  String get settingsPermissionDenied => 'Denied';

  @override
  String get settingsPermissionBlocked => 'Blocked';

  @override
  String get settingsPermissionNotRequested => 'Not requested';

  @override
  String get settingsPermissionUnknown => 'Unknown';

  @override
  String get settingsPermissionRestricted => 'Restricted';

  @override
  String get settingsPermissionUnsupported => 'Unavailable on this device';

  @override
  String get settingsPermissionEnable => 'Enable';

  @override
  String get settingsPermissionRequest => 'Request permission';

  @override
  String get settingsOpenDeviceSettings => 'Open settings';

  @override
  String get settingsNotificationsRestricted =>
      'Notifications are restricted by your device.';

  @override
  String get settingsPermissionPromptTitle =>
      'Never miss an important reminder';

  @override
  String get settingsPermissionPromptBody =>
      'Allow Nuvora to send notifications so you can stay on top of your tasks and reminders.';

  @override
  String get settingsNotNow => 'Not now';

  @override
  String get settingsEnableNotifications => 'Enable notifications';

  @override
  String get settingsPermissionGrantedMessage => 'Device permission granted.';

  @override
  String get settingsPermissionDeniedMessage =>
      'Device permission not granted. You can try again later.';

  @override
  String get settingsPermissionRequestError =>
      'Could not request notification permission. Please try again.';

  @override
  String get settingsPermissionBlockedTitle =>
      'Device notifications are blocked';

  @override
  String get settingsPermissionBlockedBody =>
      'You can enable notifications from your device settings to receive your reminders.';

  @override
  String get settingsMaybeLater => 'Maybe later';

  @override
  String get settingsOpenDeviceSettingsError =>
      'Could not open device settings.';

  @override
  String get settingsNotificationSaveError =>
      'Could not update notification preference.';

  @override
  String unsupportedLanguage(String language) {
    return 'Unsupported language: $language';
  }

  @override
  String get homeGoodMorning => 'Good morning';

  @override
  String get homeGoodAfternoon => 'Good afternoon';

  @override
  String get homeGoodEvening => 'Good evening';

  @override
  String get homeMotto => 'A little progress, one step at a time.';

  @override
  String get homeQuickActions => 'Quick Actions';

  @override
  String get homeQuickActionsSubtitle => 'Make space for what matters';

  @override
  String get homeCreateTask => 'Create Task';

  @override
  String get homeCreateNote => 'Create Note';

  @override
  String get homeCreateReminder => 'Create Reminder';

  @override
  String get homeFocus => 'Today\'s Focus';

  @override
  String get homeProgressTitle => 'YOUR PROGRESS TODAY';

  @override
  String get homeTasksTitle => 'Your tasks';

  @override
  String get homeTaskLoadError => 'Could not load tasks.';

  @override
  String get homeDashboardLoading => 'Loading your dashboard...';

  @override
  String get homeFreshStart => 'A fresh start';

  @override
  String homeProgress(String percent) {
    return '$percent complete';
  }

  @override
  String get homeNoTasksToday => 'No tasks due today.';

  @override
  String homeTodayCompleted(int total, int completed) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$completedString of $totalString tasks due today completed',
      one: '$completedString of $totalString task due today completed',
    );
    return '$_temp0';
  }

  @override
  String homeTodayPending(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tasks due today remaining',
      one: '$countString task due today remaining',
    );
    return '$_temp0';
  }

  @override
  String homeTodayCompletedCompact(int total, int completed) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$completedString of $totalString tasks completed',
      one: '$completedString of $totalString task completed',
    );
    return '$_temp0';
  }

  @override
  String homeTodayPendingCompact(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tasks remaining',
      one: '$countString task remaining',
    );
    return '$_temp0';
  }

  @override
  String get homeProgressSemantics => 'Tasks due today completed';

  @override
  String get homeYourDay => 'Your day';

  @override
  String get homeYourDaySubtitle => 'Today, overdue, and ready when you are';

  @override
  String get homeTasksLoading => 'Loading tasks...';

  @override
  String get homeEmptyTasks => 'Nothing on your list';

  @override
  String get homeEmptyTasksDetail =>
      'Tasks due today and unscheduled tasks will appear here.';

  @override
  String homeMoreTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString more on your list',
      one: '$countString more on your list',
    );
    return '$_temp0';
  }

  @override
  String homeSeeAllTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'See all tasks ($countString)';
  }

  @override
  String get homeCompleted => 'Completed';

  @override
  String get homeOverdue => 'Overdue';

  @override
  String get homeNoDueDate => 'No due date';

  @override
  String get homeDueToday => 'Due today';

  @override
  String homeMarkIncomplete(String title) {
    return 'Mark $title incomplete';
  }

  @override
  String homeMarkComplete(String title) {
    return 'Complete $title';
  }

  @override
  String get homeStaleTasks => 'Your data changed. Tasks have been refreshed.';

  @override
  String get homeUpdateTaskError => 'Could not update task. Please try again.';

  @override
  String get homeUpcomingReminders => 'Upcoming reminders';

  @override
  String get homeUpcomingSubtitle => 'A gentle heads-up for what is next';

  @override
  String get homeReminderLoadError => 'Could not load reminders.';

  @override
  String get homeRemindersLoading => 'Loading reminders...';

  @override
  String get homeRetryReminders => 'Retry reminders';

  @override
  String get homeEmptyReminders => 'No upcoming reminders';

  @override
  String get homeEmptyRemindersDetail =>
      'Your upcoming reminders will appear here.';

  @override
  String get navigationHome => 'Home';

  @override
  String get navigationTasks => 'Tasks';

  @override
  String get navigationNotes => 'Notes';

  @override
  String get navigationInsights => 'Insights';

  @override
  String get navigationCalendar => 'Calendar';

  @override
  String get navigationSettings => 'Settings';

  @override
  String get navigationSearch => 'Search';

  @override
  String get navigationMore => 'More';

  @override
  String get navigationMoreSections => 'More sections';

  @override
  String get navigationCloseSections => 'Close sections';

  @override
  String get retry => 'Retry';

  @override
  String firstWeekTitle(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Your first week · Day $dayString of 7';
  }

  @override
  String get firstWeekHeading => 'Your first week';

  @override
  String firstWeekDayLabel(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Day $dayString of 7';
  }

  @override
  String get firstWeekSinceSetup => 'Your progress since starting with Nuvora';

  @override
  String get firstWeekTimelineLegend => 'Elapsed days · Today · Upcoming days';

  @override
  String firstWeekDayElapsed(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Day $dayString: elapsed since setup';
  }

  @override
  String firstWeekDayCurrent(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Day $dayString: current day';
  }

  @override
  String firstWeekDayUpcoming(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Day $dayString: upcoming';
  }

  @override
  String firstWeekTaskCounts(int due, int pending, int completed) {
    final intl.NumberFormat dueNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dueString = dueNumberFormat.format(due);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    return 'Today: $dueString pending · $pendingString pending in total · $completedString completed';
  }

  @override
  String firstWeekDueTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today: $countString tasks pending',
      one: 'Today: $countString task pending',
    );
    return '$_temp0';
  }

  @override
  String firstWeekPendingTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total pending: $countString';
  }

  @override
  String firstWeekCompletedTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total completed: $countString';
  }

  @override
  String firstWeekCompletedMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tasks completed',
      one: 'Task completed',
    );
    return '$_temp0';
  }

  @override
  String firstWeekPendingMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tasks pending',
      one: 'Task pending',
    );
    return '$_temp0';
  }

  @override
  String firstWeekReminderMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Active reminders today',
      one: 'Active reminder today',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekReminderMetricLabel => 'Active reminders today';

  @override
  String firstWeekTaskPriority(String title, String priority) {
    return '$title · $priority priority';
  }

  @override
  String get priorityLow => 'low';

  @override
  String get priorityMedium => 'medium';

  @override
  String get priorityHigh => 'high';

  @override
  String get priorityUrgent => 'urgent';

  @override
  String get firstWeekLoading => 'Loading reminders and recorded activity...';

  @override
  String get firstWeekLoadError =>
      'Could not load reminders or recorded activity.';

  @override
  String firstWeekReminders(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today: $countString active reminders',
      one: 'Today: $countString active reminder',
    );
    return '$_temp0';
  }

  @override
  String firstWeekActivity(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'At least $countString days creating tasks or reminders.',
      one: 'At least $countString day creating tasks or reminders.',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekActivityUnknown => 'Other days are unknown.';

  @override
  String firstWeekActivitySummary(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'At least $countString days with tasks or reminders created; activity on other days is unknown.',
      one:
          'At least $countString day with tasks or reminders created; activity on other days is unknown.',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekDismiss => 'Dismiss suggestion';

  @override
  String get firstWeekOpenTasks => 'Open tasks';

  @override
  String get firstWeekOpenCalendar => 'Open calendar';

  @override
  String get firstWeekPlanTomorrow => 'Plan tomorrow';

  @override
  String get firstWeekTasksSuggestion =>
      'Start by adding a task you want to work on.';

  @override
  String get firstWeekRemindersSuggestion =>
      'A reminder can help you remember a task or activity.';

  @override
  String get firstWeekPlanningSuggestion =>
      'Add dates or priorities to tasks and use the calendar to plan.';

  @override
  String get firstWeekInsightsSuggestion =>
      'Insights: completed tasks and history that grows with your data.';

  @override
  String get firstWeekInsightsTitle => 'Your Insights';

  @override
  String get firstWeekExploreTasks => 'Explore tasks';

  @override
  String get firstWeekExploreReminders => 'Explore reminders';

  @override
  String get firstWeekExplorePlanning => 'Explore planning';

  @override
  String get firstWeekExploreInsights => 'Explore insights';

  @override
  String get firstWeekSaveError =>
      'Could not save your choice. Please try again.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get notesAll => 'All Notes';

  @override
  String get notesActive => 'Active Notes';

  @override
  String get notesActiveSection => 'Active notes';

  @override
  String get notesArchivedSection => 'Archived notes';

  @override
  String get notesArchived => 'Archived';

  @override
  String get notesArchivedTitle => 'Archived Notes';

  @override
  String get notesLoading => 'Loading notes...';

  @override
  String get notesLoadingArchived => 'Loading archived notes...';

  @override
  String get notesError => 'Error loading notes';

  @override
  String get notesErrorArchived => 'Error loading archived notes';

  @override
  String get notesFilters => 'Filters';

  @override
  String notesFilterCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Filters ($countString)';
  }

  @override
  String notesResults(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString results',
      one: '$countString result',
    );
    return '$_temp0';
  }

  @override
  String notesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString notes',
      one: '$countString note',
    );
    return '$_temp0';
  }

  @override
  String notesArchivedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString archived',
      one: '$countString archived',
    );
    return '$_temp0';
  }

  @override
  String get clearAll => 'Clear all';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get notesArchivedSubtitle =>
      'Revisit and restore your archived ideas.';

  @override
  String get notesAllSubtitle => 'Browse active and archived ideas.';

  @override
  String get notesSubtitle => 'Capture, connect, and revisit your ideas.';

  @override
  String get notesSearch => 'Search notes...';

  @override
  String get notesNew => 'New Note';

  @override
  String get notesEdit => 'Edit Note';

  @override
  String get notesNoMatch => 'No matching notes';

  @override
  String get notesNoMatchDetail => 'No notes match the selected filters';

  @override
  String get notesAdjustFilters =>
      'Adjust your filters or clear them to see notes.';

  @override
  String get notesNoArchived => 'No archived notes';

  @override
  String get notesNoArchivedYet => 'No archived notes yet';

  @override
  String get notesArchivedReference =>
      'Archived notes remain available for reference';

  @override
  String get notesNotFound => 'No notes found';

  @override
  String get notesAdjustSearch => 'Try adjusting your search';

  @override
  String get notesFirstIdea => 'Capture your first idea';

  @override
  String get notesNoneYet => 'No notes yet';

  @override
  String get notesCreateFirst => 'Create your first note';

  @override
  String get notesPinnedArchived => 'Pinned archived notes';

  @override
  String get notesOtherArchived => 'Other archived notes';

  @override
  String get notesSummary => 'Knowledge summary';

  @override
  String get notesYouHave => 'You have notes';

  @override
  String get notesPinnedIdeas => 'Pinned ideas';

  @override
  String get notesCreatedRecently => 'Created recently';

  @override
  String get notesPinned => 'Pinned notes';

  @override
  String get notesRecent => 'Recent notes';

  @override
  String get notesReview => 'Suggested review';

  @override
  String notesReviewCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Review $countString recent notes to keep ideas fresh.',
      one: 'Review $countString recent note to keep ideas fresh.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteTitle => 'Delete note?';

  @override
  String get notesDeleteMessage =>
      'This note will be removed from your notes. This action cannot be undone in the app.';

  @override
  String get notesDeleteError => 'Could not delete note';

  @override
  String get notesUnpinError => 'Could not unpin note';

  @override
  String get notesPinError => 'Could not pin note';

  @override
  String get notesArchiveSuccess => 'Note archived';

  @override
  String get notesUnarchiveSuccess => 'Note unarchived';

  @override
  String get notesArchiveError => 'Could not archive note';

  @override
  String get notesUnarchiveError => 'Could not unarchive note';

  @override
  String get notesStale => 'Data changed. Open the note again.';

  @override
  String get notesUpdateError => 'Could not update note';

  @override
  String get notesSaveError => 'Could not save note';

  @override
  String get notesUnarchive => 'Unarchive note';

  @override
  String get notesArchive => 'Archive note';

  @override
  String get notesUnpin => 'Unpin note';

  @override
  String get notesPin => 'Pin note';

  @override
  String get notesTitleField => 'Title';

  @override
  String get notesTitleHint => 'Enter note title';

  @override
  String get notesTitleRequired => 'Title is required';

  @override
  String get notesContentField => 'Content';

  @override
  String get notesContentHint => 'Write your note...';

  @override
  String get notesContentRequired => 'Content is required';

  @override
  String get notesUpdate => 'Update Note';

  @override
  String get notesCreate => 'Create Note';

  @override
  String get notesFilterTitle => 'Filter notes';

  @override
  String get notesCloseFilters => 'Close filters';

  @override
  String get notesFilterPinned => 'Pinned';

  @override
  String get notesFilterUpdated => 'Updated';

  @override
  String get showResults => 'Show results';

  @override
  String get chooseDateRange => 'Choose date range';

  @override
  String get notesAllLower => 'All notes';

  @override
  String get notesPinnedFilter => 'Pinned';

  @override
  String get notesUnpinnedFilter => 'Unpinned';

  @override
  String get notesActiveFilter => 'Active';

  @override
  String get notesAnyDate => 'Any date';

  @override
  String get notesToday => 'Today';

  @override
  String get notesYesterday => 'Yesterday';

  @override
  String get notesLast7Days => 'Last 7 days';

  @override
  String get notesLast30Days => 'Last 30 days';

  @override
  String get notesThisMonth => 'This month';

  @override
  String get notesCustomRange => 'Custom range';

  @override
  String notesDaysAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days ago',
      one: '$countString day ago',
    );
    return '$_temp0';
  }

  @override
  String notesWeeksAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString weeks ago',
      one: '$countString week ago',
    );
    return '$_temp0';
  }

  @override
  String notesAddReminderFor(String title) {
    return 'Add reminder for $title';
  }

  @override
  String notesPinNamed(String title) {
    return 'Pin note $title';
  }

  @override
  String notesUnpinNamed(String title) {
    return 'Unpin note $title';
  }

  @override
  String notesArchiveNamed(String title) {
    return 'Archive note $title';
  }

  @override
  String notesUnarchiveNamed(String title) {
    return 'Unarchive note $title';
  }

  @override
  String notesDeleteNamed(String title) {
    return 'Delete note $title';
  }

  @override
  String notesDeletePinnedNamed(String title) {
    return 'Delete pinned note $title';
  }

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get remindersSubtitle =>
      'Schedule and manage your time-sensitive alerts.';

  @override
  String get remindersEmpty => 'No reminders yet';

  @override
  String get remindersNoneScheduled => 'No reminders scheduled';

  @override
  String get remindersEmptyDescription =>
      'Reminders will alert you when tasks or notes need attention.';

  @override
  String get remindersNoMatch => 'No matching reminders';

  @override
  String get remindersNoMatchDetail =>
      'No reminders match the selected filters';

  @override
  String get remindersAdjustFilters =>
      'Adjust your filters or clear them to see reminders.';

  @override
  String get remindersUpcoming => 'Upcoming';

  @override
  String get remindersInactive => 'Inactive';

  @override
  String get remindersCreate => 'Create';

  @override
  String remindersTotal(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString total';
  }

  @override
  String get remindersUpdateError => 'Could not update reminder';

  @override
  String get remindersDeleteError => 'Could not delete reminder';

  @override
  String get remindersNoRelated => 'No related item';

  @override
  String get remindersRelatedNotFound => 'Related item not found';

  @override
  String get remindersDeleteTitle => 'Delete reminder?';

  @override
  String get remindersDeleteMessage =>
      'This reminder will be removed from your reminders. This action cannot be undone in the app.';

  @override
  String get remindersError => 'Error loading reminders';

  @override
  String get remindersFilterTitle => 'Filter reminders';

  @override
  String get remindersStatus => 'Status';

  @override
  String get remindersDate => 'Date';

  @override
  String get remindersTime => 'Time';

  @override
  String get remindersType => 'Type';

  @override
  String get remindersAllTypes => 'All types';

  @override
  String get remindersAll => 'All';

  @override
  String get remindersActive => 'Active';

  @override
  String get remindersInactiveFilter => 'Inactive';

  @override
  String get remindersTomorrow => 'Tomorrow';

  @override
  String get remindersThisWeek => 'This week';

  @override
  String get remindersNext7Days => 'Next 7 days';

  @override
  String get remindersPastDue => 'Past due';

  @override
  String get remindersTask => 'Task';

  @override
  String get remindersNote => 'Note';

  @override
  String get remindersTaskBadge => 'TASK';

  @override
  String get remindersNoteBadge => 'NOTE';

  @override
  String get remindersSelectDate => 'Select reminder date';

  @override
  String get remindersSelectTime => 'Select reminder time';

  @override
  String get remindersStale => 'Data changed. Open the reminder again.';

  @override
  String get remindersSaveError => 'Could not save reminder';

  @override
  String get remindersDeleteDialogTitle => 'Delete Reminder';

  @override
  String get remindersDeleteQuestion =>
      'Are you sure you want to delete this reminder?';

  @override
  String get remindersEdit => 'Edit Reminder';

  @override
  String get remindersCreateTitle => 'Create Reminder';

  @override
  String get remindersDeleteTooltip => 'Delete reminder';

  @override
  String get remindersTitleHint => 'Enter reminder title';

  @override
  String get remindersDescription => 'Description';

  @override
  String get remindersDescriptionHint => 'Enter reminder details (optional)';

  @override
  String get remindersSaving => 'Saving...';

  @override
  String get remindersUpdate => 'Update Reminder';

  @override
  String remindersTodayTime(String time) {
    return 'Today · $time';
  }

  @override
  String remindersTomorrowTime(String time) {
    return 'Tomorrow · $time';
  }

  @override
  String remindersYesterdayTime(String time) {
    return 'Yesterday · $time';
  }

  @override
  String remindersDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String remindersDeactivateNamed(String title) {
    return 'Deactivate reminder $title';
  }

  @override
  String remindersActivateNamed(String title) {
    return 'Activate reminder $title';
  }

  @override
  String remindersDeleteNamed(String title) {
    return 'Delete reminder $title';
  }

  @override
  String get remindersOpenRelated => 'Open related item';

  @override
  String get remindersRelated => 'Related';
}
