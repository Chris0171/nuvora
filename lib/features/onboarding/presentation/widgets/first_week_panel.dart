import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/features/onboarding/domain/first_week_experience.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class FirstWeekPanel extends ConsumerStatefulWidget {
  const FirstWeekPanel({
    super.key,
    required this.settings,
    required this.tasks,
    required this.onOpenTasks,
    required this.onOpenCalendar,
    required this.onPlanTomorrow,
    required this.onOpenInsights,
    this.clock,
  });

  final UserSettings settings;
  final List<Task> tasks;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenCalendar;
  final VoidCallback onPlanTomorrow;
  final VoidCallback onOpenInsights;
  final DateTime Function()? clock;

  @override
  ConsumerState<FirstWeekPanel> createState() => _FirstWeekPanelState();
}

class _FirstWeekPanelState extends ConsumerState<FirstWeekPanel>
    with WidgetsBindingObserver {
  Timer? _midnight;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
  }

  @override
  void didUpdateWidget(covariant FirstWeekPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.firstWeekStartDate !=
        widget.settings.firstWeekStartDate) {
      _scheduleMidnight();
    }
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = widget.clock?.call() ?? DateTime.now();
    if (FirstWeekExperience.dayNumber(
          widget.settings.firstWeekStartDate,
          now,
        ) ==
        null) {
      return;
    }
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleMidnight();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _scheduleMidnight();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  Future<void> _acknowledge(
    FirstWeekSuggestion suggestion, {
    VoidCallback? open,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(userSettingsProvider.notifier)
          .dismissFirstWeekSuggestion(suggestion);
      if (mounted) open?.call();
    } catch (error, stack) {
      const AppLogger(
        'FirstWeek',
      ).error('Could not save suggestion preference', error, stack);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.firstWeekSaveError,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final now = widget.clock?.call() ?? DateTime.now();
    final start = widget.settings.firstWeekStartDate;
    final day = FirstWeekExperience.dayNumber(start, now);
    if (!widget.settings.hasCompletedOnboarding ||
        day == null ||
        start == null) {
      return const SizedBox.shrink();
    }
    final remindersAsync = ref.watch(remindersProvider);
    final activeTasks = widget.tasks.where(
      (task) => !task.archived && task.deletedAt == null,
    );
    final pending = activeTasks.where((task) => !task.isCompleted).toList();
    final completed = activeTasks.where((task) => task.isCompleted).length;
    final dueToday = pending.where((task) {
      final due = task.dueDate?.toLocal();
      return due != null && DateUtils.isSameDay(due, now);
    }).toList();
    final daySize = (MediaQuery.textScalerOf(context).scale(16) + AppSpacing.sm)
        .clamp(AppSpacing.xxl, double.infinity);
    final minimumDaySize =
        MediaQuery.textScalerOf(context).scale(16) + AppSpacing.sm;
    final identity = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Theme.of(context).brightness,
    );
    final dueReminders = remindersAsync.whenOrNull(
      data: (reminders) => reminders
          .where(
            (reminder) =>
                reminder.isActive &&
                !reminder.archived &&
                reminder.deletedAt == null &&
                DateUtils.isSameDay(reminder.scheduledAt.toLocal(), now),
          )
          .length,
    );
    final suggestion = remindersAsync.whenOrNull(
      data: (reminders) => FirstWeekExperience.suggestion(
        settings: widget.settings,
        day: day,
        tasks: widget.tasks,
        reminders: reminders,
      ),
    );
    final insightsAction = FilledButton(
      onPressed: _saving
          ? null
          : suggestion == FirstWeekSuggestion.insights
          ? () => _acknowledge(
              FirstWeekSuggestion.insights,
              open: widget.onOpenInsights,
            )
          : widget.onOpenInsights,
      child: Text(strings.firstWeekExploreInsights),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Container(
        key: const ValueKey('first-week-panel'),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.mainCard),
          border: Border.all(color: context.appBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  strings.firstWeekHeading,
                  style: AppTypography.headlineMedium,
                ),
                Text(
                  strings.firstWeekDayLabel(day),
                  style: AppTypography.labelMedium.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.firstWeekSinceSetup,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final size = math.min(
                  daySize,
                  math.max(
                    minimumDaySize,
                    (constraints.maxWidth - 6 * AppSpacing.xs) / 7,
                  ),
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var index = 1; index <= 7; index++) ...[
                        if (index > 1) const SizedBox(width: AppSpacing.xs),
                        Semantics(
                          label: index < day
                              ? strings.firstWeekDayElapsed(index)
                              : index == day
                              ? strings.firstWeekDayCurrent(index)
                              : strings.firstWeekDayUpcoming(index),
                          selected: index == day,
                          child: ExcludeSemantics(
                            child: Container(
                              key: ValueKey('first-week-day-$index'),
                              width: size,
                              height: size,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == day
                                    ? context.appPrimary
                                    : index < day
                                    ? identity.primaryContainer
                                    : context.appSurface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: index == day
                                      ? context.appPrimary
                                      : context.appBorder,
                                ),
                              ),
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatDecimal(index),
                                style: AppTypography.labelMedium.copyWith(
                                  color: index == day
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : index < day
                                      ? identity.onPrimaryContainer
                                      : context.appTextPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.firstWeekTimelineLegend,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _WeekMetric(
                    key: const ValueKey('first-week-metric-completed'),
                    value: completed,
                    color: context.appSuccess,
                    label: strings.firstWeekCompletedMetric(completed),
                    semanticsLabel: strings.firstWeekCompletedTasks(completed),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _WeekMetric(
                    key: const ValueKey('first-week-metric-pending'),
                    value: pending.length,
                    color: context.appError,
                    label: strings.firstWeekPendingMetric(pending.length),
                    semanticsLabel: strings.firstWeekPendingTasks(
                      pending.length,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _WeekMetric(
                    key: const ValueKey('first-week-metric-reminders'),
                    value: dueReminders,
                    color: context.appWarning,
                    label: dueReminders == null
                        ? strings.firstWeekReminderMetricLabel
                        : strings.firstWeekReminderMetric(dueReminders),
                    semanticsLabel: dueReminders == null
                        ? remindersAsync.hasError
                              ? strings.firstWeekLoadError
                              : strings.firstWeekLoading
                        : strings.firstWeekReminders(dueReminders),
                    error: remindersAsync.hasError,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              strings.firstWeekDueTasks(dueToday.length),
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
            for (final task in dueToday.take(2))
              TextButton(
                onPressed: widget.onOpenTasks,
                child: Text(
                  strings.firstWeekTaskPriority(
                    task.title,
                    switch (task.priority) {
                      Priority.low => strings.priorityLow,
                      Priority.medium => strings.priorityMedium,
                      Priority.high => strings.priorityHigh,
                      Priority.urgent => strings.priorityUrgent,
                    },
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            remindersAsync.when(
              loading: () => Text(strings.firstWeekLoading),
              error: (error, stack) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.firstWeekLoadError),
                  TextButton(
                    onPressed: () => ref.invalidate(remindersProvider),
                    child: Text(strings.retry),
                  ),
                ],
              ),
              data: (reminders) {
                final activityDays = FirstWeekExperience.recordedCreationDays(
                  start: start,
                  now: now,
                  tasks: widget.tasks,
                  reminders: reminders,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.firstWeekActivitySummary(activityDays),
                      style: AppTypography.bodySmall.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                    if (suggestion != null &&
                        suggestion != FirstWeekSuggestion.insights) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(_suggestionText(suggestion)),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            if (suggestion == FirstWeekSuggestion.insights)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.appPrimaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.insights_outlined,
                          size: AppDimensions.iconSmall,
                          color: context.appPrimary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.firstWeekInsightsTitle,
                                style: AppTypography.labelLarge,
                              ),
                              Text(
                                strings.firstWeekInsightsSuggestion,
                                style: AppTypography.bodySmall.copyWith(
                                  color: context.appTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    insightsAction,
                  ],
                ),
              )
            else
              insightsAction,
            Wrap(
              spacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (suggestion != null &&
                    suggestion != FirstWeekSuggestion.insights)
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => _acknowledge(
                            suggestion,
                            open: _destination(suggestion),
                          ),
                    child: Text(_suggestionAction(suggestion)),
                  ),
                if (suggestion != null)
                  TextButton(
                    onPressed: _saving ? null : () => _acknowledge(suggestion),
                    child: Text(strings.firstWeekDismiss),
                  ),
                TextButton.icon(
                  onPressed: widget.onOpenTasks,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  icon: const Icon(
                    Icons.task_alt_outlined,
                    size: AppDimensions.iconSmall,
                  ),
                  label: Text(strings.firstWeekOpenTasks),
                ),
                TextButton.icon(
                  onPressed: widget.onOpenCalendar,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    size: AppDimensions.iconSmall,
                  ),
                  label: Text(strings.firstWeekOpenCalendar),
                ),
                TextButton.icon(
                  onPressed: widget.onPlanTomorrow,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  icon: const Icon(
                    Icons.event_outlined,
                    size: AppDimensions.iconSmall,
                  ),
                  label: Text(strings.firstWeekPlanTomorrow),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _suggestionText(FirstWeekSuggestion suggestion) {
    final strings = AppLocalizations.of(context)!;
    return switch (suggestion) {
      FirstWeekSuggestion.tasks => strings.firstWeekTasksSuggestion,
      FirstWeekSuggestion.reminders => strings.firstWeekRemindersSuggestion,
      FirstWeekSuggestion.planning => strings.firstWeekPlanningSuggestion,
      FirstWeekSuggestion.insights => strings.firstWeekInsightsSuggestion,
    };
  }

  String _suggestionAction(FirstWeekSuggestion suggestion) {
    final strings = AppLocalizations.of(context)!;
    return switch (suggestion) {
      FirstWeekSuggestion.tasks => strings.firstWeekExploreTasks,
      FirstWeekSuggestion.reminders => strings.firstWeekExploreReminders,
      FirstWeekSuggestion.planning => strings.firstWeekExplorePlanning,
      FirstWeekSuggestion.insights => strings.firstWeekExploreInsights,
    };
  }

  VoidCallback _destination(FirstWeekSuggestion suggestion) =>
      switch (suggestion) {
        FirstWeekSuggestion.tasks => widget.onOpenTasks,
        FirstWeekSuggestion.reminders ||
        FirstWeekSuggestion.planning => widget.onOpenCalendar,
        FirstWeekSuggestion.insights => widget.onOpenInsights,
      };
}

class _WeekMetric extends StatelessWidget {
  const _WeekMetric({
    super.key,
    required this.value,
    required this.color,
    required this.label,
    required this.semanticsLabel,
    this.error = false,
  });

  final int? value;
  final Color color;
  final String label;
  final String semanticsLabel;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    child: ExcludeSemantics(
      child: Column(
        children: [
          if (value == null)
            SizedBox(
              height: AppSpacing.xxl,
              child: Center(
                child: error
                    ? Icon(
                        Icons.error_outline,
                        size: AppDimensions.iconSmall,
                        color: context.appTextSecondary,
                      )
                    : SizedBox(
                        width: AppDimensions.iconSmall,
                        height: AppDimensions.iconSmall,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.appPrimary,
                        ),
                      ),
              ),
            )
          else
            Text(
              MaterialLocalizations.of(context).formatDecimal(value!),
              style: AppTypography.headlineLarge.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
