import 'dart:async';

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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Container(
        key: const ValueKey('first-week-panel'),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: context.appBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.firstWeekTitle(day),
              style: AppTypography.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              strings.firstWeekSinceSetup,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.firstWeekTaskCounts(
                dueToday.length,
                pending.length,
                completed,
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
                final dueReminders = reminders
                    .where(
                      (reminder) =>
                          reminder.isActive &&
                          !reminder.archived &&
                          reminder.deletedAt == null &&
                          DateUtils.isSameDay(
                            reminder.scheduledAt.toLocal(),
                            now,
                          ),
                    )
                    .length;
                final activityDays = FirstWeekExperience.recordedCreationDays(
                  start: start,
                  now: now,
                  tasks: widget.tasks,
                  reminders: reminders,
                );
                final suggestion = FirstWeekExperience.suggestion(
                  settings: widget.settings,
                  day: day,
                  tasks: widget.tasks,
                  reminders: reminders,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.firstWeekReminders(dueReminders)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      strings.firstWeekActivity(activityDays),
                      style: AppTypography.bodySmall.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                    if (suggestion != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(_suggestionText(suggestion)),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _acknowledge(
                                    suggestion,
                                    open: _destination(suggestion),
                                  ),
                            child: Text(_suggestionAction(suggestion)),
                          ),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _acknowledge(suggestion),
                            child: Text(strings.firstWeekDismiss),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                TextButton(
                  onPressed: widget.onOpenTasks,
                  child: Text(strings.firstWeekOpenTasks),
                ),
                TextButton(
                  onPressed: widget.onOpenCalendar,
                  child: Text(strings.firstWeekOpenCalendar),
                ),
                TextButton(
                  onPressed: widget.onPlanTomorrow,
                  child: Text(strings.firstWeekPlanTomorrow),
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
