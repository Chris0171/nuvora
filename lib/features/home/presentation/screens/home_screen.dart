import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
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
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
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
  final _confirmedTaskCompletions = <String, bool>{};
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
      if (mounted) {
        _confirmedTaskCompletions[task.id] = !task.isCompleted;
        final tasks = ref.read(tasksProvider).valueOrNull;
        final now = DateTime.now();
        final due = task.dueDate?.toLocal();
        final completesDay =
            !task.isCompleted &&
            due != null &&
            DateUtils.isSameDay(due, now) &&
            tasks != null &&
            tasks.any(
              (item) =>
                  item.id == task.id &&
                  !item.archived &&
                  item.deletedAt == null &&
                  item.dueDate != null &&
                  DateUtils.isSameDay(item.dueDate!.toLocal(), now),
            ) &&
            tasks
                .where(
                  (item) =>
                      !item.archived &&
                      item.deletedAt == null &&
                      item.dueDate != null &&
                      DateUtils.isSameDay(item.dueDate!.toLocal(), now),
                )
                .every(
                  (item) =>
                      _confirmedTaskCompletions[item.id] ?? item.isCompleted,
                );
        final feedback = completesDay
            ? HapticFeedback.mediumImpact()
            : HapticFeedback.lightImpact();
        unawaited(
          feedback.catchError((Object error, StackTrace stack) {
            _log.error('Could not provide haptic feedback', error, stack);
          }),
        );
        _refreshTasks();
      }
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
    ref.listen<AsyncValue<List<Task>>>(tasksProvider, (previous, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      final states = {
        for (final task in next.requireValue) task.id: task.isCompleted,
      };
      _confirmedTaskCompletions.removeWhere(
        (id, value) => !_updatingTasks.contains(id) || states[id] == value,
      );
    });
    final tasks = ref.watch(tasksProvider);
    final reminders = ref.watch(remindersProvider);
    final categories = ref.watch(categoriesProvider);
    final categoryNames = <String, String>{
      for (final category in categories.valueOrNull ?? [])
        category.id: category.name,
    };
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              MaterialLocalizations.of(
                                context,
                              ).formatFullDate(now),
                              style: AppTypography.labelMedium.copyWith(
                                color: context.appTextSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _greeting(now),
                              style: AppTypography.displayMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              strings.homeMotto,
                              style: AppTypography.bodyMedium.copyWith(
                                color: context.appTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      _IconBadge(
                        icon: now.hour < 18
                            ? Icons.wb_sunny_outlined
                            : Icons.nightlight_round,
                        color: context.appPrimary,
                      ),
                    ],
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
                      final actionWidth =
                          (constraints.maxWidth - 2 * AppSpacing.sm) / 3;
                      final labelsFit =
                          actionWidth >= AppDimensions.minimumTouchTarget &&
                          [
                            strings.homeCreateTask,
                            strings.homeCreateNote,
                            strings.homeCreateReminder,
                          ].every((label) {
                            final painter =
                                TextPainter(
                                  text: TextSpan(
                                    text: label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.merge(AppTypography.labelLarge),
                                  ),
                                  textDirection: Directionality.of(context),
                                  textScaler: MediaQuery.textScalerOf(context),
                                  locale: Localizations.localeOf(context),
                                  maxLines: 2,
                                )..layout(
                                  maxWidth:
                                      actionWidth -
                                      2 * (AppSpacing.xs + AppBorder.thin),
                                );
                            final fits = !painter.didExceedMaxLines;
                            painter.dispose();
                            return fits;
                          });
                      if (!labelsFit) {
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
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(width: AppSpacing.sm),
                              Expanded(child: actions[i]),
                            ],
                          ],
                        ),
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
                        categoryNames: categoryNames,
                        categoriesError: categories.hasError,
                        onRetryCategories: () =>
                            ref.invalidate(categoriesProvider),
                      );
                      final upcoming = _RemindersSection(
                        reminders: reminders,
                        now: now,
                        onRetry: () => ref.invalidate(remindersProvider),
                        onOpen: _openReminder,
                      );
                      if (constraints.maxWidth >=
                              AppResponsive.navigationRailBreakpoint &&
                          MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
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

enum _DashboardVariant { standard, elevated, accent, subtle }

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    super.key,
    required this.child,
    this.variant = _DashboardVariant.standard,
    this.accentColor,
  });

  final Widget child;
  final _DashboardVariant variant;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (variant) {
      _DashboardVariant.standard ||
      _DashboardVariant.elevated => scheme.surface,
      _DashboardVariant.accent => accentColor ?? scheme.primaryContainer,
      _DashboardVariant.subtle => scheme.surfaceContainerLow,
    };
    final hasShadow =
        variant == _DashboardVariant.elevated ||
        (variant == _DashboardVariant.standard &&
            scheme.brightness == Brightness.light);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(
        variant == _DashboardVariant.accent ? AppSpacing.xl : AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: color,
        border: variant == _DashboardVariant.accent
            ? null
            : Border.all(color: context.appBorder.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(AppRadius.mainCard),
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: scheme.shadow.withValues(
                    alpha: scheme.brightness == Brightness.dark ? 0.03 : 0.05,
                  ),
                  blurRadius: variant == _DashboardVariant.elevated ? 20 : 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class _AnimatedProgress extends StatefulWidget {
  const _AnimatedProgress({
    super.key,
    required this.progress,
    required this.builder,
  });

  final double progress;
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<_AnimatedProgress> createState() => _AnimatedProgressState();
}

class _AnimatedProgressState extends State<_AnimatedProgress>
    with TickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 800);
  static const _maxFrameStep = Duration(milliseconds: 34);

  late final _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  // Drives the controller instead of forward(): wall-clock time would skip most
  // of the fill after a slow frame (app startup) or while Home is hidden.
  late final Ticker _ticker = createTicker(_onTick);
  late Tween<double> _tween = Tween(begin: 0, end: widget.progress);
  Duration _lastElapsed = Duration.zero;
  // Home stays mounted when the user leaves it; TickerMode tells when it is
  // hidden (another section or an opaque route) and when it is entered again.
  ValueListenable<TickerModeData>? _tickerMode;
  bool _visible = false;
  bool _reduceMotion = false;

  double get _value =>
      _tween.transform(Curves.easeInOutCubic.transform(_controller.value));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = AppMotion.prefersReducedMotion(context);
    final motionReduced = reduceMotion && !_reduceMotion;
    _reduceMotion = reduceMotion;
    final tickerMode = TickerMode.getValuesNotifier(context);
    if (tickerMode != _tickerMode) {
      _tickerMode?.removeListener(_onVisibilityChanged);
      _tickerMode = tickerMode..addListener(_onVisibilityChanged);
    }
    if (motionReduced) _play();
    _onVisibilityChanged();
  }

  @override
  void didUpdateWidget(_AnimatedProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress == widget.progress) return;
    _tween = Tween(begin: _visible ? _value : 0, end: widget.progress);
    if (_visible || _reduceMotion) _play();
  }

  void _onVisibilityChanged() {
    final visible = _tickerMode!.value.enabled;
    if (visible == _visible) return;
    _visible = visible;
    _tween = Tween(begin: 0, end: widget.progress);
    if (visible) {
      _play();
    } else if (!_reduceMotion) {
      // Rewind while hidden so the next entry never flashes the final value.
      _ticker.stop();
      _controller.value = 0;
    }
  }

  void _play() {
    _ticker.stop();
    _lastElapsed = Duration.zero;
    if (_reduceMotion || _tween.begin == _tween.end) {
      _controller.value = 1;
      return;
    }
    _controller.value = 0;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    var step = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    if (step > _maxFrameStep) step = _maxFrameStep;
    _controller.value += step.inMicroseconds / _duration.inMicroseconds;
    if (_controller.isCompleted) _ticker.stop();
  }

  @override
  void dispose() {
    _tickerMode?.removeListener(_onVisibilityChanged);
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _value),
  );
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
    final brightness = Theme.of(context).brightness;
    final green = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    );
    final background = brightness == Brightness.dark
        ? green.primaryContainer
        : green.primary;
    final foreground = brightness == Brightness.dark
        ? green.onPrimaryContainer
        : green.onPrimary;
    final strings = AppLocalizations.of(context)!;
    final percentFormat = NumberFormat.decimalPercentPattern(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 0,
    );
    return _DashboardCard(
      key: const ValueKey('home-progress-card'),
      variant: _DashboardVariant.accent,
      accentColor: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.homeProgressTitle,
                  style: AppTypography.labelMedium.copyWith(color: foreground),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Icon(Icons.auto_awesome_outlined, color: foreground),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (tasks == null)
            _InlineState(
              text: error
                  ? strings.homeTaskLoadError
                  : strings.homeDashboardLoading,
              onRetry: error ? onRetry : null,
              foreground: foreground,
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final numberStyle = Theme.of(context).textTheme.bodyMedium!
                    .merge(AppTypography.displayMedium)
                    .copyWith(
                      color: AppColors.lightSurface,
                      fontWeight: FontWeight.w600,
                    );
                final textScaler = MediaQuery.textScalerOf(context);
                final numberSize = numberStyle.fontSize!;
                final numberMeasure = TextPainter(
                  text: TextSpan(
                    text: percentFormat.format(1),
                    style: numberStyle,
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: textScaler,
                  locale: Localizations.localeOf(context),
                )..layout();
                final ringSize = math.min(
                  constraints.maxWidth,
                  textScaler.scale(numberSize) <= numberSize
                      ? 2 * AppDimensions.minimumTouchTarget
                      : math.max(
                          2 * AppDimensions.minimumTouchTarget,
                          numberMeasure.width + AppSpacing.lg,
                        ),
                );
                numberMeasure.dispose();
                final ring = _AnimatedProgress(
                  key: const ValueKey('home-progress-animation'),
                  progress: progress,
                  builder: (context, value) {
                    final animatedPercent = percentFormat.format(value);
                    final celebration = progress == 1 && value > 0.9
                        ? 0.03 * math.sin(math.pi * (value - 0.9) / 0.1)
                        : 0.0;
                    return SizedBox(
                      width: ringSize,
                      height: ringSize,
                      child: Transform.scale(
                        scale: 1 + celebration,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (value >= 1)
                              DecoratedBox(
                                key: const ValueKey(
                                  'home-progress-complete-ring',
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.lightSurface,
                                    width: AppSpacing.sm,
                                  ),
                                ),
                              ),
                            CircularProgressIndicator(
                              key: const ValueKey('home-daily-progress'),
                              value: value,
                              strokeWidth: AppSpacing.sm,
                              strokeCap: StrokeCap.round,
                              trackGap: 0,
                              color: AppColors.lightSurface,
                              backgroundColor:
                                  (brightness == Brightness.dark
                                          ? green.primary
                                          : green.primaryContainer)
                                      .withValues(alpha: 0.3),
                              semanticsLabel: strings.homeProgressSemantics,
                            ),
                            Center(
                              child: ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      animatedPercent,
                                      key: const ValueKey(
                                        'home-progress-percent',
                                      ),
                                      style: numberStyle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (total == 0) ...[
                      Text(
                        strings.homeFreshStart,
                        style: AppTypography.headlineMedium.copyWith(
                          color: foreground,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      total == 0
                          ? strings.homeNoTasksToday
                          : strings.homeTodayCompletedCompact(total, completed),
                      semanticsLabel: total == 0
                          ? strings.homeNoTasksToday
                          : strings.homeTodayCompleted(total, completed),
                      style: AppTypography.bodySmall.copyWith(
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      strings.homeTodayPendingCompact(total - completed),
                      semanticsLabel: strings.homeTodayPending(
                        total - completed,
                      ),
                      style: AppTypography.labelMedium.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                );
                if (constraints.maxWidth <
                        ringSize +
                            AppSpacing.sm +
                            2 * AppDimensions.minimumTouchTarget ||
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
                    const SizedBox(width: AppSpacing.sm),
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
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    this.trailing,
  });
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.headlineLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: AppTypography.bodyMedium.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: AppSpacing.sm),
        trailing!,
      ],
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
    required this.categoryNames,
    required this.categoriesError,
    required this.onRetryCategories,
  });

  final List<Task>? tasks;
  final bool hasError;
  final Set<String> updatingTasks;
  final VoidCallback onRetry;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;
  final VoidCallback? onOpenTasks;
  final DateTime now;
  final Map<String, String> categoryNames;
  final bool categoriesError;
  final VoidCallback onRetryCategories;

  @override
  Widget build(BuildContext context) {
    final dayStart = DateTime(now.year, now.month, now.day);
    final strings = AppLocalizations.of(context)!;
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categoriesError &&
              (tasks?.any((task) => task.categoryId != null) ?? false))
            _InlineState(
              text: strings.taskCategoriesError,
              onRetry: onRetryCategories,
            ),
          _SectionHeading(
            title: strings.homeTasksTitle,
            subtitle: strings.homeYourDaySubtitle,
            trailing: tasks != null && tasks!.isNotEmpty
                ? Text(
                    NumberFormat.decimalPattern(
                      Localizations.localeOf(context).toString(),
                    ).format(tasks!.length),
                    style: AppTypography.labelLarge.copyWith(
                      color: context.appTextSecondary,
                    ),
                  )
                : null,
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
                      for (final (index, task) in tasks!.take(4).indexed) ...[
                        if (index > 0)
                          Divider(
                            height: AppSpacing.sm,
                            color: context.appBorder,
                          ),
                        _TaskRow(
                          task: task,
                          categoryName: categoryNames[task.categoryId],
                          busy: updatingTasks.contains(task.id),
                          overdue:
                              task.dueDate != null &&
                              !task.isCompleted &&
                              task.dueDate!.toLocal().isBefore(dayStart),
                          onOpen: () => onOpen(task),
                          onToggle: () => onToggle(task),
                        ),
                      ],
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
    this.categoryName,
  });
  final Task task;
  final bool busy;
  final bool overdue;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final priority = switch (task.priority) {
      Priority.low => strings.priorityLow,
      Priority.medium => strings.priorityMedium,
      Priority.high => strings.priorityHigh,
      Priority.urgent => strings.priorityUrgent,
    };
    final priorityColor = switch (task.priority) {
      Priority.low => context.appTextSecondary,
      Priority.medium => context.appInformation,
      Priority.high => context.appWarning,
      Priority.urgent => context.appError,
    };
    final due = task.dueDate?.toLocal();
    final dateLabel = due == null
        ? null
        : overdue
        ? '${strings.homeOverdue} · ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(due)}'
        : strings.homeDueToday;
    return InkWell(
      key: ValueKey('home-task-open-${task.id}'),
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Checkbox(
            key: ValueKey('home-task-toggle-${task.id}'),
            value: task.isCompleted,
            activeColor: context.appSuccess,
            checkColor: context.appSurface,
            shape: const CircleBorder(),
            onChanged: busy ? null : (_) => onToggle(),
            semanticLabel: task.isCompleted
                ? strings.homeMarkIncomplete(task.title)
                : strings.homeMarkComplete(task.title),
          ),
          Expanded(
            child: AnimatedContainer(
              duration: AppMotion.resolvedDuration(
                context,
                AppMotion.shortDuration,
              ),
              curve: AppMotion.resolvedCurve(context, AppMotion.curve),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: task.isCompleted
                      ? context.appTextSecondary
                      : context.appTextPrimary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headlineSmall.copyWith(
                        color: task.isCompleted
                            ? context.appTextSecondary
                            : context.appTextPrimary,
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
                        if (task.isCompleted)
                          Text(
                            strings.homeCompleted,
                            style: AppTypography.bodySmall.copyWith(
                              color: context.appTextSecondary,
                            ),
                          ),
                        if (dateLabel != null)
                          Text(
                            dateLabel,
                            style: AppTypography.bodySmall.copyWith(
                              color: overdue
                                  ? context.appError
                                  : context.appTextSecondary,
                            ),
                          ),
                        if (categoryName != null && categoryName!.isNotEmpty)
                          Text(
                            categoryName!,
                            style: AppTypography.bodySmall.copyWith(
                              color: context.appTextSecondary,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(
                              alpha: task.priority == Priority.high
                                  ? 0.06
                                  : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            strings.taskPriorityValue(priority),
                            style: AppTypography.labelSmall.copyWith(
                              color: priorityColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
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
            variant: _DashboardVariant.subtle,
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
                    animateReminder: true,
                  )
                : Column(
                    children: [
                      for (final (index, reminder)
                          in items.take(3).indexed) ...[
                        if (index > 0) Divider(color: context.appBorder),
                        _ReminderRow(
                          reminder: reminder,
                          onTap: () => onOpen(reminder),
                        ),
                      ],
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final strings = AppLocalizations.of(context)!;
    final dateLabel = DateUtils.isSameDay(date, today)
        ? strings.notesToday
        : DateUtils.isSameDay(date, tomorrow)
        ? strings.remindersTomorrow
        : localizations.formatMediumDate(date);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return InkWell(
      key: ValueKey('home-reminder-${reminder.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < AppResponsive.compactSettingsWidth ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final timeText = Text(
            time,
            style: AppTypography.headlineSmall.copyWith(
              color: Theme.of(context).colorScheme.tertiary,
            ),
          );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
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
                        style: AppTypography.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        dateLabel,
                        style: AppTypography.bodyMedium.copyWith(
                          color: context.appTextSecondary,
                        ),
                      ),
                      if (compact) ...[
                        const SizedBox(height: AppSpacing.xs),
                        timeText,
                      ],
                    ],
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: AppSpacing.sm),
                  timeText,
                ],
              ],
            ),
          );
        },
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
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: Icon(icon, color: color, size: 24),
  );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.detail,
    this.animateReminder = false,
  });
  final IconData icon;
  final String title;
  final String detail;
  final bool animateReminder;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: context.appPrimary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: animateReminder
            ? _ReminderBell(icon: icon, color: context.appPrimary)
            : Icon(icon, size: 40, color: context.appPrimary),
      ),
      const SizedBox(width: AppSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              detail,
              style: AppTypography.bodyMedium.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ReminderBell extends StatefulWidget {
  const _ReminderBell({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  State<_ReminderBell> createState() => _ReminderBellState();
}

class _ReminderBellState extends State<_ReminderBell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final Animation<double> _angle;
  ScrollPosition? _position;
  Timer? _timer;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _angle = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 0.10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.10, end: -0.08), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -0.08, end: 0.04), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 0.04, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (_position != position) {
      _position?.removeListener(_scheduleVisibilityCheck);
      _position = position;
      _position?.addListener(_scheduleVisibilityCheck);
    }
    _enabled =
        !AppMotion.prefersReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    _scheduleVisibilityCheck();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _updateVisibility();
  }

  @override
  void didChangeMetrics() => _scheduleVisibilityCheck();

  void _scheduleVisibilityCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateVisibility();
    });
  }

  void _updateVisibility() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final render = context.findRenderObject();
    var visible =
        _enabled &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        render is RenderBox &&
        render.attached &&
        render.hasSize;
    if (visible) {
      final box = render;
      var bounds = Offset.zero & MediaQuery.sizeOf(context);
      final Object? viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport is RenderBox && viewport.attached && viewport.hasSize) {
        bounds = bounds.intersect(
          MatrixUtils.transformRect(
            viewport.getTransformTo(null),
            Offset.zero & viewport.size,
          ),
        );
      }
      final iconBounds = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      visible = !bounds.isEmpty && bounds.overlaps(iconBounds);
    }
    if (visible && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 2), (_) {
        _controller.forward(from: 0);
      });
    } else if (!visible && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _controller.reset();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position?.removeListener(_scheduleVisibilityCheck);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _scheduleVisibilityCheck();
    return AnimatedBuilder(
      animation: _angle,
      child: Icon(widget.icon, size: 40, color: widget.color),
      builder: (context, child) => Center(
        child: Transform.rotate(
          key: const ValueKey('home-reminder-bell'),
          angle: _angle.value,
          alignment: Alignment.topCenter,
          child: child,
        ),
      ),
    );
  }
}

class _InlineState extends StatelessWidget {
  const _InlineState({
    required this.text,
    this.onRetry,
    this.retryLabel,
    this.foreground,
  });
  final String text;
  final VoidCallback? onRetry;
  final String? retryLabel;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final message = Text(
      text,
      style: AppTypography.bodyMedium.copyWith(
        color: foreground ?? context.appTextSecondary,
      ),
    );
    if (onRetry != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: foreground ?? context.appError,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                message,
                TextButton(
                  onPressed: onRetry,
                  style: foreground == null
                      ? null
                      : TextButton.styleFrom(foregroundColor: foreground),
                  child: Text(
                    retryLabel ?? AppLocalizations.of(context)!.retry,
                  ),
                ),
              ],
            ),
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
            color: foreground ?? context.appPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: message),
      ],
    );
  }
}

class _QuickAction extends StatefulWidget {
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
  State<_QuickAction> createState() => _QuickActionState();
}

class _QuickActionState extends State<_QuickAction> {
  static const _hoverDuration = Duration(milliseconds: 110);
  static const _pressDuration = Duration(milliseconds: 60);

  bool _pressed = false;
  bool _hovered = false;
  bool _pointerDown = false;
  bool _pressCompleted = false;

  // A short tap releases before the press is visible, so the release waits for
  // the press-in to finish. The action itself is never delayed.
  void _setPressed(bool down) {
    _pointerDown = down;
    if (down && !_pressed) {
      setState(() {
        _pressed = true;
        _pressCompleted = false;
      });
    } else if (!down &&
        _pressed &&
        (_pressCompleted || AppMotion.prefersReducedMotion(context))) {
      setState(() => _pressed = false);
    }
  }

  void _onScaleEnd() {
    // With reduced motion this runs during build and release is immediate.
    if (!_pressed || AppMotion.prefersReducedMotion(context)) return;
    _pressCompleted = true;
    if (!_pointerDown) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolvedDuration(
      context,
      _pressed ? _pressDuration : _hoverDuration,
    );
    final highlight = _pressed
        ? 2 * AppOpacity.stateLayer
        : _hovered
        ? AppOpacity.stateLayer
        : 0.0;
    return AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: duration,
      curve: AppMotion.resolvedCurve(context, AppMotion.curve),
      onEnd: _onScaleEnd,
      child: Material(
        color: Color.alphaBlend(
          context.appPrimary.withValues(alpha: highlight),
          context.appSurface,
        ),
        elevation: _hovered ? AppElevation.xs : AppElevation.none,
        animationDuration: duration,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: InkWell(
            onTap: widget.onTap,
            onTapCancel: () => _setPressed(false),
            onHighlightChanged: _setPressed,
            onHover: (hovered) => setState(() => _hovered = hovered),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: AnimatedContainer(
              duration: duration,
              constraints: const BoxConstraints(minHeight: 108),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: _hovered
                      ? context.appPrimary.withValues(
                          alpha: AppOpacity.secondary,
                        )
                      : context.appBorder.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _IconBadge(icon: widget.icon, color: widget.color),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.label,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.merge(AppTypography.labelLarge),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
