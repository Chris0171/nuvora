import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

enum CalendarView { day, week, month }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialDate, this.clock});

  final DateTime? initialDate;
  final DateTime Function()? clock;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _selectedDate;
  late int _preferredDayOfMonth;
  CalendarView _view = CalendarView.month;

  DateTime get _today => _dateOnly((widget.clock ?? DateTime.now)());

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _addCalendarDays(DateTime value, int days) =>
      DateTime(value.year, value.month, value.day + days);

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnly(
      widget.initialDate ?? (widget.clock ?? DateTime.now)(),
    );
    _preferredDayOfMonth = _selectedDate.day;
  }

  List<Task> _datedActiveTasks(List<Task> tasks) => tasks
      .where(
        (task) =>
            task.dueDate != null && !task.archived && task.deletedAt == null,
      )
      .toList(growable: false);

  List<Task> _tasksForDate(List<Task> tasks, DateTime date) => tasks
      .where((task) => DateUtils.isSameDay(task.dueDate, date))
      .toList(growable: false);

  List<Reminder> _validReminders(List<Reminder> reminders) => reminders
      .where((reminder) => !reminder.archived && reminder.deletedAt == null)
      .toList(growable: false);

  List<Reminder> _validActiveReminders(List<Reminder> reminders) =>
      _validReminders(
        reminders,
      ).where((reminder) => reminder.isActive).toList(growable: false);

  List<Reminder> _remindersForDate(List<Reminder> reminders, DateTime date) =>
      reminders
          .where((reminder) => DateUtils.isSameDay(reminder.scheduledAt, date))
          .toList(growable: false);

  Future<void> _openTask(Task task) async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(builder: (_) => TaskDetailScreen(task: task)),
    );
  }

  Future<void> _openReminder(Reminder reminder) async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(
        builder: (_) => CreateReminderScreen(initialReminder: reminder),
      ),
    );
  }

  Future<void> _createTask() async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(
        builder: (_) => CreateTaskScreen(initialDueDate: _selectedDate),
      ),
    );
  }

  Future<void> _createReminder() async {
    await Navigator.of(context).push<void>(
      AppPageRoute<void>(
        builder: (_) => CreateReminderScreen(initialDate: _selectedDate),
      ),
    );
  }

  Future<void> _toggleTaskCompleted(Task task) async {
    try {
      await ref
          .read(taskControllerProvider)
          .markTaskAsCompleted(
            taskId: task.id,
            isCompleted: !task.isCompleted,
            dataGeneration: task.dataGeneration,
          );
      ref
        ..invalidate(tasksProvider)
        ..invalidate(activeTasksProvider)
        ..invalidate(archivedTasksProvider);
    } catch (_) {
      if (mounted)
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.taskUpdateError,
        );
    }
  }

  Future<void> _toggleReminderActive(Reminder reminder) async {
    try {
      await ref
          .read(reminderControllerProvider)
          .setReminderActive(
            reminderId: reminder.id,
            isActive: !reminder.isActive,
            dataGeneration: reminder.dataGeneration,
          );
      ref.invalidate(remindersProvider);
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.remindersUpdateError,
        );
      }
    }
  }

  void _selectDate(DateTime date) => setState(() {
    _selectedDate = _dateOnly(date);
    _preferredDayOfMonth = _selectedDate.day;
  });

  void _movePeriod(int amount) {
    setState(() {
      switch (_view) {
        case CalendarView.day:
          _selectedDate = _addCalendarDays(_selectedDate, amount);
          _preferredDayOfMonth = _selectedDate.day;
        case CalendarView.week:
          _selectedDate = _addCalendarDays(_selectedDate, amount * 7);
          _preferredDayOfMonth = _selectedDate.day;
        case CalendarView.month:
          final month = DateTime(
            _selectedDate.year,
            _selectedDate.month + amount,
            1,
          );
          final day = _preferredDayOfMonth.clamp(
            1,
            DateUtils.getDaysInMonth(month.year, month.month),
          );
          _selectedDate = DateTime(month.year, month.month, day);
      }
    });
  }

  String _periodTitle(MaterialLocalizations localizations) {
    switch (_view) {
      case CalendarView.day:
        return localizations.formatFullDate(_selectedDate);
      case CalendarView.week:
        final start = _weekStart(_selectedDate);
        final end = _addCalendarDays(start, 6);
        return '${localizations.formatMediumDate(start)} – ${localizations.formatMediumDate(end)}';
      case CalendarView.month:
        return localizations.formatMonthYear(_selectedDate);
    }
  }

  DateTime _weekStart(DateTime date) =>
      _addCalendarDays(_dateOnly(date), -(date.weekday - DateTime.monday));

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final horizontalPadding = AppResponsive.pagePadding(context);
    final tasksAsync = ref.watch(activeTasksProvider);
    final tasks = tasksAsync.maybeWhen(
      data: _datedActiveTasks,
      orElse: () => const <Task>[],
    );
    final remindersAsync = ref.watch(remindersProvider);
    final reminders = remindersAsync.maybeWhen(
      data: _validActiveReminders,
      orElse: () => const <Reminder>[],
    );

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
                horizontalPadding,
                AppSpacing.lg,
                horizontalPadding,
                112,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Icon(
                          Icons.calendar_month_rounded,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.calendarPlanning,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                            Text(
                              strings.navigationCalendar,
                              style: theme.textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _buildPeriodCard(context, localizations),
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedSwitcher(
                    duration: AppMotion.resolvedDuration(
                      context,
                      AppMotion.duration,
                    ),
                    switchInCurve: AppMotion.resolvedCurve(
                      context,
                      AppMotion.curve,
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_view),
                      child: switch (_view) {
                        CalendarView.month => _buildMonth(
                          context,
                          localizations,
                          tasks,
                          tasksAsync,
                          reminders,
                          remindersAsync,
                        ),
                        CalendarView.week => _buildWeek(
                          context,
                          localizations,
                          tasks,
                          tasksAsync,
                          reminders,
                          remindersAsync,
                        ),
                        CalendarView.day => _buildDay(
                          context,
                          localizations,
                          tasksAsync,
                          remindersAsync,
                        ),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodCard(
    BuildContext context,
    MaterialLocalizations localizations,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('calendar-previous'),
                  tooltip: AppLocalizations.of(context)!.calendarPrevious,
                  onPressed: () => _movePeriod(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration,
                    child: Text(
                      _periodTitle(localizations),
                      key: ValueKey(_periodTitle(localizations)),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('calendar-next'),
                  tooltip: AppLocalizations.of(context)!.calendarNext,
                  onPressed: () => _movePeriod(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (MediaQuery.sizeOf(context).width <
                AppResponsive.compactActionsBreakpoint)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _todayButton(),
                  Center(child: _viewSelector(context)),
                ],
              )
            else
              Row(
                children: [
                  _todayButton(),
                  const Spacer(),
                  _viewSelector(context),
                ],
              ),
            Divider(color: scheme.outlineVariant.withValues(alpha: 0.6)),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                localizations.formatFullDate(_selectedDate),
                key: const ValueKey('calendar-selected-date-label'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _todayButton() => TextButton.icon(
    key: const ValueKey('calendar-today'),
    onPressed: () => _selectDate(_today),
    icon: const Icon(Icons.today_outlined, size: 18),
    label: Text(AppLocalizations.of(context)!.notesToday),
  );

  Widget _viewSelector(BuildContext context) => SegmentedButton<CalendarView>(
    showSelectedIcon: false,
    segments: [
      ButtonSegment(
        value: CalendarView.day,
        label: Text(AppLocalizations.of(context)!.calendarDay),
      ),
      ButtonSegment(
        value: CalendarView.week,
        label: Text(AppLocalizations.of(context)!.calendarWeek),
      ),
      ButtonSegment(
        value: CalendarView.month,
        label: Text(AppLocalizations.of(context)!.calendarMonth),
      ),
    ],
    selected: {_view},
    onSelectionChanged: (selection) => setState(() => _view = selection.first),
    style: ButtonStyle(
      textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelSmall),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
    ),
  );

  Widget _buildMonth(
    BuildContext context,
    MaterialLocalizations localizations,
    List<Task> tasks,
    AsyncValue<List<Task>> tasksAsync,
    List<Reminder> reminders,
    AsyncValue<List<Reminder>> remindersAsync,
  ) {
    final strings = AppLocalizations.of(context)!;
    final weekdayFormatter = DateFormat.EEEE(
      Localizations.localeOf(context).toString(),
    );
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final firstOffset = firstOfMonth.weekday - DateTime.monday;
    final firstVisible = _addCalendarDays(firstOfMonth, -firstOffset);

    return Column(
      children: [
        Card(
          key: const ValueKey('calendar-month-view'),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth =
                    constraints.maxWidth <
                        AppResponsive.calendarMonthGridMinWidth
                    ? AppResponsive.calendarMonthGridMinWidth
                    : constraints.maxWidth;
                final textScale = MediaQuery.textScalerOf(
                  context,
                ).scale(1).clamp(1.0, double.infinity).toDouble();
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: contentWidth,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (var index = 0; index < 7; index++)
                              Expanded(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.sm,
                                    ),
                                    child: Semantics(
                                      label: weekdayFormatter.format(
                                        DateTime(2020, 1, 6 + index),
                                      ),
                                      excludeSemantics: true,
                                      child: Text(
                                        localizations.narrowWeekdays[(index +
                                                1) %
                                            7],
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        GridView.builder(
                          key: const ValueKey('calendar-month-grid'),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: 42,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisExtent:
                                    54 * textScale + 32 * (textScale - 1),
                              ),
                          itemBuilder: (context, index) {
                            final date = _addCalendarDays(firstVisible, index);
                            return _buildDateCell(
                              context,
                              date,
                              isInCurrentMonth:
                                  date.month == _selectedDate.month,
                              localizations: localizations,
                              taskCount: _tasksForDate(tasks, date).length,
                              reminderCount: _remindersForDate(
                                reminders,
                                date,
                              ).length,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _buildTasksPanel(
          context,
          tasksAsync,
          startDate: _selectedDate,
          dayCount: 1,
          title: strings.calendarTasksFor(
            localizations.formatMediumDate(_selectedDate),
          ),
          emptyMessage: strings.calendarNoTasksDay,
        ),
        const SizedBox(height: AppSpacing.md),
        _buildRemindersPanel(
          context,
          remindersAsync,
          startDate: _selectedDate,
          dayCount: 1,
          title: strings.calendarRemindersFor(
            localizations.formatMediumDate(_selectedDate),
          ),
          emptyMessage: strings.calendarNoRemindersDay,
        ),
      ],
    );
  }

  Widget _buildWeek(
    BuildContext context,
    MaterialLocalizations localizations,
    List<Task> tasks,
    AsyncValue<List<Task>> tasksAsync,
    List<Reminder> reminders,
    AsyncValue<List<Reminder>> remindersAsync,
  ) {
    final strings = AppLocalizations.of(context)!;
    final start = _weekStart(_selectedDate);
    return Column(
      children: [
        Card(
          key: const ValueKey('calendar-week-view'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth =
                    constraints.maxWidth <
                        AppResponsive.calendarMonthGridMinWidth
                    ? AppResponsive.calendarMonthGridMinWidth
                    : constraints.maxWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: contentWidth,
                    child: Row(
                      children: [
                        for (var day = 0; day < 7; day++)
                          Expanded(
                            child: _buildDateCell(
                              context,
                              _addCalendarDays(start, day),
                              isInCurrentMonth: true,
                              localizations: localizations,
                              taskCount: _tasksForDate(
                                tasks,
                                _addCalendarDays(start, day),
                              ).length,
                              reminderCount: _remindersForDate(
                                reminders,
                                _addCalendarDays(start, day),
                              ).length,
                              compact: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildTasksPanel(
          context,
          tasksAsync,
          startDate: start,
          dayCount: 7,
          title: strings.calendarTasksWeek,
          emptyMessage: strings.calendarNoTasksWeek,
          groupByDay: true,
        ),
        const SizedBox(height: AppSpacing.md),
        _buildRemindersPanel(
          context,
          remindersAsync,
          startDate: start,
          dayCount: 7,
          title: strings.calendarRemindersWeek,
          emptyMessage: strings.calendarNoRemindersWeek,
          groupByDay: true,
        ),
      ],
    );
  }

  Widget _buildDateCell(
    BuildContext context,
    DateTime date, {
    required bool isInCurrentMonth,
    required MaterialLocalizations localizations,
    int taskCount = 0,
    int reminderCount = 0,
    bool compact = false,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1).clamp(1.0, double.infinity).toDouble();
    final selected = DateUtils.isSameDay(date, _selectedDate);
    final today = DateUtils.isSameDay(date, _today);
    final foreground = selected
        ? scheme.onPrimary
        : isInCurrentMonth
        ? scheme.onSurface
        : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      onTap: () => _selectDate(date),
      label: localizations.formatFullDate(date),
      value: taskCount == 0 && reminderCount == 0
          ? null
          : [
              if (taskCount > 0) strings.calendarTaskCount(taskCount),
              if (reminderCount > 0)
                strings.calendarReminderCount(reminderCount),
            ].join(', '),
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 1 : 2),
          child: Material(
            color: selected ? scheme.primary : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: today && !selected
                  ? BorderSide(color: scheme.primary, width: 1.4)
                  : BorderSide.none,
            ),
            child: InkWell(
              key: ValueKey(
                'calendar-date-${date.year}-${date.month}-${date.day}',
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => _selectDate(date),
              child: SizedBox(
                height: (compact ? 68 : 50) * textScale + 32 * (textScale - 1),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (compact)
                      Text(
                        localizations.narrowWeekdays[date.weekday % 7],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: foreground,
                        ),
                      ),
                    Text(
                      '${date.day}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected || today
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (taskCount > 0 || reminderCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 2,
                          children: [
                            if (taskCount > 0)
                              _buildDateCount(
                                count: taskCount,
                                icon: Icons.check_circle_outline,
                                color: foreground,
                                key: ValueKey(
                                  'calendar-task-count-${date.year}-${date.month}-${date.day}',
                                ),
                              ),
                            if (reminderCount > 0)
                              _buildDateCount(
                                count: reminderCount,
                                icon: Icons.notifications_active_outlined,
                                color: foreground,
                                key: ValueKey(
                                  'calendar-reminder-count-${date.year}-${date.month}-${date.day}',
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateCount({
    required int count,
    required IconData icon,
    required Color color,
    required Key key,
  }) => Row(
    key: key,
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 10, color: color),
      Text(
        '$count',
        style: TextStyle(
          color: color,
          fontSize: 10,
          height: 1.1,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  Widget _buildDay(
    BuildContext context,
    MaterialLocalizations localizations,
    AsyncValue<List<Task>> tasksAsync,
    AsyncValue<List<Reminder>> remindersAsync,
  ) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dayTasks = tasksAsync.maybeWhen<List<Task>?>(
      data: (allTasks) =>
          _tasksForDate(_datedActiveTasks(allTasks), _selectedDate),
      orElse: () => null,
    );
    final dayReminders = remindersAsync.maybeWhen<List<Reminder>?>(
      data: (allReminders) =>
          _remindersForDate(_validReminders(allReminders), _selectedDate),
      orElse: () => null,
    );
    final hasNoActivities =
        dayTasks != null &&
        dayReminders != null &&
        dayTasks.isEmpty &&
        dayReminders.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const ValueKey('calendar-day-view'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Icon(
                    Icons.today_outlined,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizations.formatFullDate(_selectedDate),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        DateUtils.isSameDay(_selectedDate, _today)
                            ? strings.notesToday
                            : strings.calendarDailyPlan,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildDailySummary(context, tasks: dayTasks, reminders: dayReminders),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('calendar-create-task'),
              onPressed: _createTask,
              icon: const Icon(Icons.add_task_outlined),
              label: Text(strings.calendarAddTask),
            ),
            OutlinedButton.icon(
              key: const ValueKey('calendar-create-reminder'),
              onPressed: _createReminder,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(strings.calendarAddReminder),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (hasNoActivities)
          _taskStateCard(
            context,
            key: const ValueKey('calendar-daily-empty'),
            icon: Icons.event_available_outlined,
            message: strings.calendarEmptyDay,
          )
        else ...[
          _buildTasksPanel(
            context,
            tasksAsync,
            startDate: _selectedDate,
            dayCount: 1,
            title: strings.navigationTasks,
            emptyMessage: strings.calendarNoTasksDay,
            showCompletionAction: true,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildRemindersPanel(
            context,
            remindersAsync,
            startDate: _selectedDate,
            dayCount: 1,
            title: strings.remindersTitle,
            emptyMessage: strings.calendarNoRemindersDay,
            showDescription: true,
            includeInactive: true,
            showActivationAction: true,
          ),
        ],
      ],
    );
  }

  Widget _buildDailySummary(
    BuildContext context, {
    required List<Task>? tasks,
    required List<Reminder>? reminders,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pendingCount = tasks?.where((task) => !task.isCompleted).length;
    final completedCount = tasks?.where((task) => task.isCompleted).length;
    final reminderCount = reminders
        ?.where((reminder) => reminder.isActive)
        .length;

    return Card(
      key: const ValueKey('calendar-daily-summary'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _dailyMetric(
              theme,
              icon: Icons.radio_button_unchecked,
              label: strings.taskPending,
              id: 'pending',
              value: pendingCount,
              color: colorScheme.primary,
            ),
            _dailyMetric(
              theme,
              icon: Icons.check_circle_outline,
              label: strings.homeCompleted,
              id: 'completed',
              value: completedCount,
              color: colorScheme.tertiary,
            ),
            _dailyMetric(
              theme,
              icon: Icons.notifications_active_outlined,
              label: strings.remindersTitle,
              id: 'reminders',
              value: reminderCount,
              color: colorScheme.secondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dailyMetric(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String id,
    required int? value,
    required Color color,
  }) => Expanded(
    child: Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value?.toString() ?? '—',
          key: ValueKey('calendar-summary-$id'),
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall,
        ),
      ],
    ),
  );

  Widget _buildTasksPanel(
    BuildContext context,
    AsyncValue<List<Task>> tasksAsync, {
    required DateTime startDate,
    required int dayCount,
    required String title,
    required String emptyMessage,
    bool groupByDay = false,
    bool showCompletionAction = false,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return tasksAsync.when(
      data: (allTasks) {
        final dates = List<DateTime>.generate(
          dayCount,
          (day) => _addCalendarDays(startDate, day),
          growable: false,
        );
        final tasks = _datedActiveTasks(allTasks)
            .where(
              (task) =>
                  dates.any((date) => DateUtils.isSameDay(task.dueDate, date)),
            )
            .toList(growable: false);
        if (tasks.isEmpty) {
          return _taskStateCard(
            context,
            key: const ValueKey('calendar-tasks-empty'),
            icon: Icons.event_busy_outlined,
            message: emptyMessage,
          );
        }

        return Card(
          key: const ValueKey('calendar-task-panel'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    '$title (${tasks.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (groupByDay)
                  for (var day = 0; day < dayCount; day++)
                    _buildTaskDayGroup(
                      context,
                      _addCalendarDays(startDate, day),
                      tasks
                          .where(
                            (task) => DateUtils.isSameDay(
                              task.dueDate,
                              _addCalendarDays(startDate, day),
                            ),
                          )
                          .toList(growable: false),
                    )
                else
                  for (final task in tasks)
                    _buildTaskTile(
                      context,
                      task,
                      showCompletionAction: showCompletionAction,
                    ),
              ],
            ),
          ),
        );
      },
      loading: () => _taskStateCard(
        context,
        key: const ValueKey('calendar-tasks-loading'),
        icon: Icons.hourglass_top_rounded,
        message: strings.homeTasksLoading,
        loading: true,
      ),
      error: (error, stack) {
        const AppLogger('Calendar').error('Could not load tasks', error, stack);
        return _taskStateCard(
          context,
          key: const ValueKey('calendar-tasks-error'),
          icon: Icons.error_outline,
          message: strings.calendarLoadTasksError,
          action: TextButton(
            onPressed: () => ref.invalidate(activeTasksProvider),
            child: Text(strings.calendarTryAgain),
          ),
        );
      },
    );
  }

  Widget _buildTaskDayGroup(
    BuildContext context,
    DateTime date,
    List<Task> tasks,
  ) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Text(
            localizations.formatMediumDate(date),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        for (final task in tasks) _buildTaskTile(context, task),
      ],
    );
  }

  Widget _buildRemindersPanel(
    BuildContext context,
    AsyncValue<List<Reminder>> remindersAsync, {
    required DateTime startDate,
    required int dayCount,
    required String title,
    required String emptyMessage,
    bool groupByDay = false,
    bool showDescription = false,
    bool includeInactive = false,
    bool showActivationAction = false,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return remindersAsync.when(
      data: (allReminders) {
        final dates = List<DateTime>.generate(
          dayCount,
          (day) => _addCalendarDays(startDate, day),
          growable: false,
        );
        final reminders =
            (includeInactive
                    ? _validReminders(allReminders)
                    : _validActiveReminders(allReminders))
                .where(
                  (reminder) => dates.any(
                    (date) => DateUtils.isSameDay(reminder.scheduledAt, date),
                  ),
                )
                .toList()
              ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        if (reminders.isEmpty) {
          return _taskStateCard(
            context,
            key: const ValueKey('calendar-reminders-empty'),
            icon: Icons.notifications_none_outlined,
            message: emptyMessage,
          );
        }

        return Card(
          key: const ValueKey('calendar-reminder-panel'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    '$title (${reminders.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (groupByDay)
                  for (var day = 0; day < dayCount; day++)
                    _buildReminderDayGroup(
                      context,
                      _addCalendarDays(startDate, day),
                      reminders
                          .where(
                            (reminder) => DateUtils.isSameDay(
                              reminder.scheduledAt,
                              _addCalendarDays(startDate, day),
                            ),
                          )
                          .toList(growable: false),
                      showDescription: showDescription,
                      showActivationAction: showActivationAction,
                    )
                else
                  for (final reminder in reminders)
                    _buildReminderTile(
                      context,
                      reminder,
                      showDescription: showDescription,
                      showActivationAction: showActivationAction,
                    ),
              ],
            ),
          ),
        );
      },
      loading: () => _taskStateCard(
        context,
        key: const ValueKey('calendar-reminders-loading'),
        icon: Icons.hourglass_top_rounded,
        message: strings.homeRemindersLoading,
        loading: true,
      ),
      error: (error, stack) {
        const AppLogger(
          'Calendar',
        ).error('Could not load reminders', error, stack);
        return _taskStateCard(
          context,
          key: const ValueKey('calendar-reminders-error'),
          icon: Icons.error_outline,
          message: strings.calendarLoadRemindersError,
          action: TextButton(
            onPressed: () => ref.invalidate(remindersProvider),
            child: Text(strings.calendarTryAgain),
          ),
        );
      },
    );
  }

  Widget _buildReminderDayGroup(
    BuildContext context,
    DateTime date,
    List<Reminder> reminders, {
    required bool showDescription,
    required bool showActivationAction,
  }) {
    if (reminders.isEmpty) return const SizedBox.shrink();
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Text(
            localizations.formatMediumDate(date),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.tertiary,
            ),
          ),
        ),
        for (final reminder in reminders)
          _buildReminderTile(
            context,
            reminder,
            showDescription: showDescription,
            showActivationAction: showActivationAction,
          ),
      ],
    );
  }

  Widget _buildReminderTile(
    BuildContext context,
    Reminder reminder, {
    required bool showDescription,
    bool showActivationAction = false,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(reminder.scheduledAt),
    );
    final description = reminder.description?.trim();

    return Semantics(
      button: true,
      label: strings.calendarReminderSemantics(
        reminder.title,
        time,
        reminder.isActive
            ? strings.remindersActive.toLowerCase()
            : strings.remindersInactiveFilter.toLowerCase(),
      ),
      child: Card(
        key: ValueKey('calendar-reminder-card-${reminder.id}'),
        color: reminder.isActive
            ? scheme.tertiaryContainer.withValues(alpha: 0.3)
            : scheme.surfaceContainerLow,
        margin: const EdgeInsets.only(top: AppSpacing.sm),
        child: InkWell(
          key: ValueKey('calendar-reminder-${reminder.id}'),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => _openReminder(reminder),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  reminder.isActive
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: reminder.isActive
                      ? scheme.tertiary
                      : scheme.onSurfaceVariant,
                  semanticLabel: strings.taskReminder,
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
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: reminder.isActive
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      if (showActivationAction)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            reminder.isActive
                                ? strings.remindersActive
                                : strings.remindersInactiveFilter,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: reminder.isActive
                                  ? scheme.tertiary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (showDescription &&
                          description != null &&
                          description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: reminder.isActive
                        ? scheme.tertiaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    time,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: reminder.isActive
                          ? scheme.onTertiaryContainer
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (showActivationAction)
                  IconButton(
                    key: ValueKey('calendar-toggle-reminder-${reminder.id}'),
                    tooltip: reminder.isActive
                        ? strings.calendarDeactivate(reminder.title)
                        : strings.calendarActivate(reminder.title),
                    onPressed: () => _toggleReminderActive(reminder),
                    icon: Icon(
                      reminder.isActive
                          ? Icons.notifications_off_outlined
                          : Icons.notifications_active_outlined,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskTile(
    BuildContext context,
    Task task, {
    bool showCompletionAction = false,
  }) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final priorityColor = switch (task.priority) {
      Priority.low => scheme.primary,
      Priority.medium => scheme.tertiary,
      Priority.high || Priority.urgent => scheme.error,
    };

    return Card(
      key: ValueKey('calendar-task-card-${task.id}'),
      color: scheme.surfaceContainerLow,
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: InkWell(
        key: ValueKey('calendar-task-${task.id}'),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => _openTask(task),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              if (showCompletionAction)
                IconButton(
                  key: ValueKey('calendar-toggle-task-${task.id}'),
                  tooltip: task.isCompleted
                      ? strings.calendarMarkPending(task.title)
                      : strings.taskMarkCompletedNamed(task.title),
                  onPressed: () => _toggleTaskCompleted(task),
                  icon: Icon(
                    task.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: task.isCompleted ? scheme.tertiary : scheme.primary,
                  ),
                )
              else
                Icon(
                  task.isCompleted
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: task.isCompleted ? scheme.tertiary : scheme.primary,
                  semanticLabel: task.isCompleted
                      ? strings.homeCompleted
                      : strings.taskPending,
                ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    color: task.isCompleted
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  switch (task.priority) {
                    Priority.low => strings.priorityLow.toUpperCase(),
                    Priority.medium => strings.priorityMedium.toUpperCase(),
                    Priority.high => strings.priorityHigh.toUpperCase(),
                    Priority.urgent => strings.priorityUrgent.toUpperCase(),
                  },
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: priorityColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskStateCard(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String message,
    Widget? action,
    bool loading = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: key,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            if (loading) const LinearProgressIndicator(),
            Icon(
              icon,
              color: loading ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(message, textAlign: TextAlign.center),
            ?action,
          ],
        ),
      ),
    );
  }
}
