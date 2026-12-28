import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/onboarding/presentation/widgets/first_week_panel.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.onOpenTasks,
    this.onOpenCalendar,
    this.onPlanTomorrow,
    this.onOpenInsights,
  });

  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onPlanTomorrow;
  final VoidCallback? onOpenInsights;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final _updatingTasks = <String>{};
  Timer? _midnight;
  static const _log = AppLogger('Home');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (!mounted) return;
        setState(() {});
        _scheduleMidnight();
      },
    );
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

  String _greeting(DateTime now) {
    final strings = AppLocalizations.of(context)!;
    if (now.hour < 12) return strings.homeGoodMorning;
    if (now.hour < 18) return strings.homeGoodAfternoon;
    return strings.homeGoodEvening;
  }

  void _refreshTasks() {
    ref
      ..invalidate(tasksProvider)
      ..invalidate(activeTasksProvider)
      ..invalidate(archivedTasksProvider);
  }

  Future<void> _toggleTask(Task task) async {
    if (!_updatingTasks.add(task.id)) return;
    setState(() {});
    try {
      await ref
          .read(taskControllerProvider)
          .markTaskAsCompleted(
            taskId: task.id,
            isCompleted: !task.isCompleted,
            dataGeneration: task.dataGeneration,
          );
      if (mounted) _refreshTasks();
    } catch (error, stack) {
      _log.error('Could not update task', error, stack);
      if (mounted) {
        if (error is StaleDataException) _refreshTasks();
        AppFeedback.showSnackBar(
          context,
          error is StaleDataException
              ? AppLocalizations.of(context)!.homeStaleTasks
              : AppLocalizations.of(context)!.homeUpdateTaskError,
        );
      }
    } finally {
      if (mounted) setState(() => _updatingTasks.remove(task.id));
    }
  }

  Future<void> _openTask(Task task) async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(builder: (_) => TaskDetailScreen(task: task)),
    );
    if (mounted) _refreshTasks();
  }

  Future<void> _openReminder(Reminder reminder) async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(
        builder: (_) => CreateReminderScreen(initialReminder: reminder),
      ),
    );
    if (mounted) ref.invalidate(remindersProvider);
  }

  Future<void> _createTask() async {
    await Navigator.of(
      context,
    ).push<void>(AppPageRoute<void>(builder: (_) => const CreateTaskScreen()));
    if (mounted) _refreshTasks();
  }

  Future<void> _createNote() async {
    await Navigator.of(
      context,
    ).push<void>(AppPageRoute<void>(builder: (_) => const CreateNoteScreen()));
    if (!mounted) return;
    ref
      ..invalidate(notesProvider)
      ..invalidate(activeNotesProvider)
      ..invalidate(unfilteredActiveNotesProvider)
      ..invalidate(archivedNotesProvider)
      ..invalidate(allNotesProvider);
  }

  Future<void> _createReminder() async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(builder: (_) => const CreateReminderScreen()),
    );
    if (mounted) ref.invalidate(remindersProvider);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final strings = AppLocalizations.of(context)!;
    final tasks = ref.watch(tasksProvider);
    final reminders = ref.watch(remindersProvider);
    final settings = widget.onOpenTasks == null
        ? null
        : ref.watch(userSettingsProvider).valueOrNull;
    final availableTasks = tasks.hasError
        ? null
        : tasks.valueOrNull
              ?.where((task) => !task.archived && task.deletedAt == null)
              .toList();
    final todayTasks = availableTasks
        ?.where(
          (task) =>
              task.dueDate != null &&
              DateUtils.isSameDay(task.dueDate!.toLocal(), now),
        )
        .toList();
    final dayStart = DateTime(now.year, now.month, now.day);
    final relevantTasks =
        availableTasks?.where((task) {
          final due = task.dueDate?.toLocal();
          return due == null
              ? !task.isCompleted
              : DateUtils.isSameDay(due, now) ||
                    (!task.isCompleted && due.isBefore(dayStart));
        }).toList()?..sort((a, b) {
          if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
          final aDue = a.dueDate;
          final bDue = b.dueDate;
          if (aDue == null) return bDue == null ? 0 : 1;
          if (bDue == null) return -1;
          return aDue.compareTo(bDue);
        });

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppResponsive.maxContentWidth(context),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppResponsive.pagePadding(context),
                AppSpacing.lg,
                AppResponsive.pagePadding(context),
                100,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _IconBadge(
                        icon: Icons.wb_sunny_outlined,
                        color: context.appPrimary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          MaterialLocalizations.of(context).formatFullDate(now),
                          style: AppTypography.labelMedium.copyWith(
                            color: context.appTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(_greeting(now), style: AppTypography.displayMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    strings.homeMotto,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.appTextSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FadeSlideIn(
                    child: _ProgressCard(
                      tasks: todayTasks,
                      error: tasks.hasError,
                      onRetry: () => ref.invalidate(tasksProvider),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _SectionHeading(
                    title: strings.homeQuickActions,
                    subtitle: strings.homeQuickActionsSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final actions = [
                        _QuickAction(
                          icon: Icons.add_task_rounded,
                          label: strings.homeCreateTask,
                          color: Theme.of(context).colorScheme.primary,
                          onTap: _createTask,
                        ),
                        _QuickAction(
                          icon: Icons.note_add_outlined,
                          label: strings.homeCreateNote,
                          color: Theme.of(context).colorScheme.secondary,
                          onTap: _createNote,
                        ),
                        _QuickAction(
                          icon: Icons.notification_add_outlined,
                          label: strings.homeCreateReminder,
                          color: Theme.of(context).colorScheme.tertiary,
                          onTap: _createReminder,
                        ),
                      ];
                      if (constraints.maxWidth < 430) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(height: AppSpacing.sm),
                              actions[i],
                            ],
                          ],
                        );
                      }
                      return Row(
                        children: [
                          for (var i = 0; i < actions.length; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.sm),
                            Expanded(child: actions[i]),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final day = _DaySection(
                        tasks: relevantTasks,
                        hasError: tasks.hasError,
                        updatingTasks: _updatingTasks,
                        onRetry: () => ref.invalidate(tasksProvider),
                        onOpen: _openTask,
                        onToggle: _toggleTask,
                        onOpenTasks: widget.onOpenTasks,
                        now: now,
                      );
                      final upcoming = _RemindersSection(
                        reminders: reminders,
                        now: now,
                        onRetry: () => ref.invalidate(remindersProvider),
                        onOpen: _openReminder,
                      );
                      if (constraints.maxWidth >= 720) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: day),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(flex: 2, child: upcoming),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          day,
                          const SizedBox(height: AppSpacing.xl),
                          upcoming,
                        ],
                      );
                    },
                  ),
                  if (settings?.firstWeekStartDate != null &&
                      availableTasks != null &&
                      widget.onOpenTasks != null &&
                      widget.onOpenCalendar != null &&
                      widget.onPlanTomorrow != null &&
                      widget.onOpenInsights != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    FirstWeekPanel(
                      settings: settings!,
                      tasks: availableTasks,
                      onOpenTasks: widget.onOpenTasks!,
                      onOpenCalendar: widget.onOpenCalendar!,
                      onPlanTomorrow: widget.onPlanTomorrow!,
                      onOpenInsights: widget.onOpenInsights!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({required this.child, this.color, this.gradient});

  final Widget child;
  final Color? color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: gradient == null ? color ?? context.appSurface : null,
        gradient: gradient,
        border: Border.all(color: context.appBorder.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.tasks,
    required this.error,
    required this.onRetry,
  });

  final List<Task>? tasks;
  final bool error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final completed = tasks?.where((task) => task.isCompleted).length ?? 0;
    final total = tasks?.length ?? 0;
    final progress = total == 0 ? 0.0 : completed / total;
    final scheme = Theme.of(context).colorScheme;
    final strings = AppLocalizations.of(context)!;
    final percent = NumberFormat.decimalPercentPattern(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 0,
    ).format(progress);
    return _DashboardCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(
            scheme.primaryContainer.withValues(alpha: 0.65),
            scheme.surface,
          ),
          scheme.surface,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBadge(
                icon: Icons.auto_awesome_outlined,
                color: context.appPrimary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  strings.homeFocus,
                  style: AppTypography.headlineMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (tasks == null)
            _InlineState(
              text: error
                  ? strings.homeTaskLoadError
                  : strings.homeDashboardLoading,
              onRetry: error ? onRetry : null,
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final ring = TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: AppMotion.resolvedDuration(
                    context,
                    AppMotion.duration,
                  ),
                  curve: AppMotion.resolvedCurve(context, AppMotion.curve),
                  builder: (context, value, _) => SizedBox(
                    width: 104,
                    height: 104,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            key: const ValueKey('home-daily-progress'),
                            value: value,
                            strokeWidth: 9,
                            strokeCap: StrokeCap.round,
                            color: context.appPrimary,
                            backgroundColor: scheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            semanticsLabel: strings.homeProgressSemantics,
                          ),
                        ),
                        ExcludeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                percent,
                                style: AppTypography.headlineMedium,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      total == 0
                          ? strings.homeFreshStart
                          : strings.homeProgress(percent),
                      style: AppTypography.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      total == 0
                          ? strings.homeNoTasksToday
                          : strings.homeTodayCompleted(total, completed),
                      style: AppTypography.bodyMedium.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      strings.homeTodayPending(total - completed),
                      style: AppTypography.labelMedium.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                  ],
                );
                if (constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ring,
                      const SizedBox(height: AppSpacing.md),
                      details,
                    ],
                  );
                }
                return Row(
                  children: [
                    ring,
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(child: details),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppTypography.headlineLarge),
      const SizedBox(height: AppSpacing.xs),
      Text(
        subtitle,
        style: AppTypography.bodySmall.copyWith(
          color: context.appTextSecondary,
        ),
      ),
    ],
  );
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.tasks,
    required this.hasError,
    required this.updatingTasks,
    required this.onRetry,
    required this.onOpen,
    required this.onToggle,
    required this.onOpenTasks,
    required this.now,
  });

  final List<Task>? tasks;
  final bool hasError;
  final Set<String> updatingTasks;
  final VoidCallback onRetry;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;
  final VoidCallback? onOpenTasks;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final dayStart = DateTime(now.year, now.month, now.day);
    final strings = AppLocalizations.of(context)!;
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(
            title: strings.homeYourDay,
            subtitle: strings.homeYourDaySubtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          _DashboardCard(
            child: tasks == null
                ? _InlineState(
                    text: hasError
                        ? strings.homeTaskLoadError
                        : strings.homeTasksLoading,
                    onRetry: hasError ? onRetry : null,
                  )
                : tasks!.isEmpty
                ? _EmptyMessage(
                    icon: Icons.task_alt_rounded,
                    title: strings.homeEmptyTasks,
                    detail: strings.homeEmptyTasksDetail,
                  )
                : Column(
                    children: [
                      for (final task in tasks!.take(4))
                        _TaskRow(
                          task: task,
                          busy: updatingTasks.contains(task.id),
                          overdue:
                              task.dueDate != null &&
                              !task.isCompleted &&
                              task.dueDate!.toLocal().isBefore(dayStart),
                          onOpen: () => onOpen(task),
                          onToggle: () => onToggle(task),
                        ),
                      if (tasks!.length > 4)
                        onOpenTasks == null
                            ? Text(strings.homeMoreTasks(tasks!.length - 4))
                            : TextButton(
                                onPressed: onOpenTasks,
                                child: Text(
                                  strings.homeSeeAllTasks(tasks!.length),
                                ),
                              ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.busy,
    required this.overdue,
    required this.onOpen,
    required this.onToggle,
  });
  final Task task;
  final bool busy;
  final bool overdue;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final label = task.isCompleted
        ? strings.homeCompleted
        : overdue
        ? strings.homeOverdue
        : task.dueDate == null
        ? strings.homeNoDueDate
        : strings.homeDueToday;
    final priority = switch (task.priority) {
      Priority.low => strings.priorityLow,
      Priority.medium => strings.priorityMedium,
      Priority.high => strings.priorityHigh,
      Priority.urgent => strings.priorityUrgent,
    };
    final highlighted =
        !task.isCompleted &&
        (task.priority == Priority.high || task.priority == Priority.urgent);
    return AnimatedContainer(
      duration: AppMotion.resolvedDuration(context, AppMotion.shortDuration),
      curve: AppMotion.resolvedCurve(context, AppMotion.curve),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: task.isCompleted
            ? context.appSuccess.withValues(alpha: 0.07)
            : highlighted
            ? context.appWarning.withValues(alpha: 0.08)
            : context.appSurfaceSecondary.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Checkbox(
            key: ValueKey('home-task-toggle-${task.id}'),
            value: task.isCompleted,
            activeColor: context.appSuccess,
            checkColor: context.appSurface,
            onChanged: busy ? null : (_) => onToggle(),
            semanticLabel: task.isCompleted
                ? strings.homeMarkIncomplete(task.title)
                : strings.homeMarkComplete(task.title),
          ),
          Expanded(
            child: InkWell(
              key: ValueKey('home-task-open-${task.id}'),
              onTap: onOpen,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelLarge.copyWith(
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          label,
                          style: AppTypography.bodySmall.copyWith(
                            color: overdue
                                ? context.appWarning
                                : context.appTextSecondary,
                          ),
                        ),
                        Text(
                          strings.taskPriorityValue(priority),
                          style: AppTypography.bodySmall.copyWith(
                            color: highlighted
                                ? context.appWarning
                                : context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.appTextSecondary),
        ],
      ),
    );
  }
}

class _RemindersSection extends StatelessWidget {
  const _RemindersSection({
    required this.reminders,
    required this.now,
    required this.onRetry,
    required this.onOpen,
  });
  final AsyncValue<List<Reminder>> reminders;
  final DateTime now;
  final VoidCallback onRetry;
  final ValueChanged<Reminder> onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final items =
        reminders.hasError
              ? null
              : reminders.valueOrNull
                    ?.where(
                      (reminder) =>
                          reminder.isActive &&
                          !reminder.archived &&
                          reminder.deletedAt == null &&
                          !reminder.scheduledAt.isBefore(now),
                    )
                    .toList()
          ?..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(
            title: strings.homeUpcomingReminders,
            subtitle: strings.homeUpcomingSubtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          _DashboardCard(
            color: Color.alphaBlend(
              Theme.of(
                context,
              ).colorScheme.tertiaryContainer.withValues(alpha: 0.3),
              context.appSurface,
            ),
            child: items == null
                ? _InlineState(
                    text: reminders.hasError
                        ? strings.homeReminderLoadError
                        : strings.homeRemindersLoading,
                    onRetry: reminders.hasError ? onRetry : null,
                    retryLabel: strings.homeRetryReminders,
                  )
                : items.isEmpty
                ? _EmptyMessage(
                    icon: Icons.notifications_none_rounded,
                    title: strings.homeEmptyReminders,
                    detail: strings.homeEmptyRemindersDetail,
                  )
                : Column(
                    children: [
                      for (final reminder in items.take(3))
                        _ReminderRow(
                          reminder: reminder,
                          onTap: () => onOpen(reminder),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.reminder, required this.onTap});
  final Reminder reminder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = reminder.scheduledAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    return InkWell(
      key: ValueKey('home-reminder-${reminder.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            _IconBadge(
              icon: Icons.notifications_active_outlined,
              color: Theme.of(context).colorScheme.tertiary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${localizations.formatMediumDate(date)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
                    style: AppTypography.bodySmall.copyWith(
                      color: context.appTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.appTextSecondary),
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Icon(icon, color: color, size: 22),
  );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _IconBadge(icon: icon, color: context.appPrimary),
      const SizedBox(width: AppSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              detail,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _InlineState extends StatelessWidget {
  const _InlineState({required this.text, this.onRetry, this.retryLabel});
  final String text;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final message = Text(
      text,
      style: AppTypography.bodyMedium.copyWith(color: context.appTextSecondary),
    );
    if (onRetry != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          message,
          TextButton(
            onPressed: onRetry,
            child: Text(retryLabel ?? AppLocalizations.of(context)!.retry),
          ),
        ],
      );
    }
    return Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.appPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: message),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.appSurface,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: context.appBorder.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            _IconBadge(icon: icon, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(label, style: AppTypography.labelLarge)),
          ],
        ),
      ),
    ),
  );
}
