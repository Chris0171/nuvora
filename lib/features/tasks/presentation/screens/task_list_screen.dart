import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/destructive_confirmation.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/application/task_filters.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/services/task_metrics_calculator.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/features/tasks/presentation/widgets/task_item.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  TaskFilters _filters = const TaskFilters();

  bool get _showArchived => _filters.status == TaskStatusFilter.archived;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.maybeWhen(
      data: (items) => items,
      orElse: () => const <Category>[],
    );
    final Map<String, String> categoryById = <String, String>{
      for (final category in categories) category.id: category.name,
    };
    final tasksAsync = _showArchived
        ? ref.watch(archivedTasksProvider)
        : ref.watch(activeTasksProvider);
    final resultCount = tasksAsync.maybeWhen(
      data: (tasks) => _filters.applyTo(tasks).length,
      orElse: () => null,
    );
    final stateChild = tasksAsync.when(
      data: (tasks) {
        if (tasks.isEmpty) {
          return AppEmptyState(
            key: ValueKey(
              _showArchived ? 'tasks-archived-empty' : 'tasks-active-empty',
            ),
            icon: _showArchived
                ? Icons.archive_outlined
                : Icons.check_circle_outline,
            title: _showArchived
                ? strings.taskNoneArchived
                : strings.taskStartPlanning,
            detail: _showArchived
                ? strings.taskArchiveHint
                : strings.taskNoneYet,
            description: _showArchived
                ? strings.taskArchiveReference
                : strings.taskCreateFirstDescription,
            button: _showArchived
                ? null
                : ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        AppPageRoute<void>(
                          builder: (_) => const CreateTaskScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: Text(strings.taskCreateFirst),
                  ),
          );
        }

        final filteredTasks = _filters.applyTo(tasks);
        if (filteredTasks.isEmpty) {
          return AppEmptyState(
            key: const ValueKey('tasks-filtered-empty'),
            icon: Icons.filter_alt_off_outlined,
            title: strings.taskNoMatch,
            detail: strings.taskNoMatchDetail,
            description: strings.taskAdjustFilters,
            button: TextButton.icon(
              key: const ValueKey('tasks-clear-filters-empty'),
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear_all),
              label: Text(strings.clearFilters),
            ),
          );
        }

        if (_showArchived) {
          return ListView(
            key: ValueKey('tasks-archived-data-${filteredTasks.length}'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: AppSpacing.md,
            ),
            children: [
              _TaskPrioritySection(
                title: strings.notesArchived,
                tasks: filteredTasks,
                emptyText: strings.taskNoneArchived,
                childBuilder: (task) => _taskTile(context, task, categoryById),
              ),
            ],
          );
        }

        final progress = const TaskMetricsCalculator().calculateCompletionRate(
          tasks,
        );
        final progressLabel = strings.taskCompletionToday(
          (progress * 100).round(),
        );

        final mustDoNow = filteredTasks
            .where(
              (task) =>
                  !task.isCompleted &&
                  (task.priority == Priority.high ||
                      task.priority == Priority.urgent),
            )
            .toList();
        final upcoming = filteredTasks
            .where(
              (task) =>
                  !task.isCompleted &&
                  (task.priority == Priority.medium ||
                      task.priority == Priority.low),
            )
            .toList();
        final completedToday = filteredTasks
            .where((task) => task.isCompleted)
            .toList();

        return ListView(
          key: ValueKey('tasks-active-data-${filteredTasks.length}'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.md,
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: context.appBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.taskDailyScore,
                    style: AppTypography.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    progressLabel,
                    style: AppTypography.bodySmall.copyWith(
                      color: context.appTextSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: AppMotion.duration,
                      curve: AppMotion.curve,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 8,
                          backgroundColor: context.appSurfaceSecondary,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            context.appPrimary,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _TaskPrioritySection(
              title: strings.taskMustDo,
              tasks: mustDoNow,
              emptyText: strings.taskNoUrgent,
              childBuilder: (task) => _taskTile(context, task, categoryById),
            ),
            _TaskPrioritySection(
              title: strings.remindersUpcoming,
              tasks: upcoming,
              emptyText: strings.taskNoUpcoming,
              childBuilder: (task) => _taskTile(context, task, categoryById),
            ),
            _TaskPrioritySection(
              title: strings.taskCompletedToday,
              tasks: completedToday,
              emptyText: strings.taskNoneCompleted,
              childBuilder: (task) => _taskTile(context, task, categoryById),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        );
      },
      loading: () => AppLoadingState(
        key: ValueKey(
          _showArchived ? 'tasks-archived-loading' : 'tasks-active-loading',
        ),
        label: _showArchived
            ? strings.taskLoadingArchived
            : strings.homeTasksLoading,
      ),
      error: (error, stack) {
        const AppLogger('Tasks').error('Could not load tasks', error, stack);
        return Center(
          key: ValueKey(
            _showArchived ? 'tasks-archived-error' : 'tasks-active-error',
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: context.appError),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _showArchived
                      ? strings.taskLoadArchivedError
                      : strings.taskLoadError,
                  style: AppTypography.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.loadDataRetry,
                  style: AppTypography.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );

    final lifecycleTabs = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.md,
        horizontalPadding,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: ChoiceChip(
              key: const ValueKey('tasks-filter-active'),
              label: Text(strings.taskActiveTasks),
              selected: !_showArchived,
              onSelected: (selected) {
                if (!selected) return;
                setState(() {
                  _filters = _filters.copyWith(status: TaskStatusFilter.active);
                });
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: ChoiceChip(
              key: const ValueKey('tasks-filter-archived'),
              label: Text(strings.notesArchived),
              selected: _showArchived,
              onSelected: (selected) {
                if (!selected) return;
                setState(() {
                  _filters = _filters.copyWith(
                    status: TaskStatusFilter.archived,
                  );
                });
              },
            ),
          ),
        ],
      ),
    );
    final filterControls = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.sm,
        horizontalPadding,
        0,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton.icon(
            key: const ValueKey('tasks-open-filters'),
            onPressed: _openFilters,
            icon: const Icon(Icons.tune),
            label: Text(
              _filters.activeFilterCount == 0
                  ? strings.notesFilters
                  : strings.notesFilterCount(_filters.activeFilterCount),
            ),
          ),
          if (resultCount != null)
            Text(
              strings.notesResults(resultCount),
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          if (_filters.hasActiveFilters)
            TextButton.icon(
              key: const ValueKey('tasks-clear-filters'),
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear_all),
              label: Text(strings.clearAll),
            ),
        ],
      ),
    );

    return AnimatedSwitcher(
      duration: motionDuration,
      switchInCurve: motionCurve,
      switchOutCurve: motionCurve,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: AppMotion.subtleOffset,
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: LayoutBuilder(
        key: ValueKey(
          _showArchived ? 'tasks-archived-view' : 'tasks-active-view',
        ),
        builder: (context, constraints) {
          if (constraints.maxHeight.isFinite) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                lifecycleTabs,
                filterControls,
                Expanded(child: stateChild),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [lifecycleTabs, filterControls, stateChild],
          );
        },
      ),
    );
  }

  Future<void> _openFilters() async {
    final filters = await showModalBottomSheet<TaskFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TaskFiltersSheet(initialFilters: _filters),
    );
    if (filters == null || !mounted) {
      return;
    }
    setState(() => _filters = filters);
  }

  void _clearFilters() {
    setState(() => _filters = const TaskFilters());
  }

  Widget _taskTile(
    BuildContext context,
    Task task,
    Map<String, String> categoryById,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TaskItem(
        key: ValueKey(task.id),
        task: task,
        categoryName: task.categoryId == null
            ? null
            : categoryById[task.categoryId!],
        onTap: () {
          Navigator.of(context).push(
            AppPageRoute<void>(builder: (_) => TaskDetailScreen(task: task)),
          );
        },
        onToggleCompleted: (value) async {
          try {
            HapticFeedback.selectionClick();
            await ref
                .read(taskControllerProvider)
                .markTaskAsCompleted(
                  taskId: task.id,
                  isCompleted: value,
                  dataGeneration: task.dataGeneration,
                );
            ref.invalidate(tasksProvider);
            ref.invalidate(activeTasksProvider);
            ref.invalidate(archivedTasksProvider);
          } catch (_) {
            if (context.mounted) {
              AppFeedback.showSnackBar(
                context,
                AppLocalizations.of(context)!.taskUpdateError,
              );
            }
          }
        },
        onDelete: () async {
          final confirmed = await showDestructiveConfirmation(
            context,
            title: AppLocalizations.of(context)!.taskDeleteTitle,
            message: AppLocalizations.of(context)!.taskDeleteMessage,
            cancelLabel: AppLocalizations.of(context)!.cancel,
            deleteLabel: AppLocalizations.of(context)!.delete,
          );
          if (!confirmed || !context.mounted) return;
          try {
            HapticFeedback.mediumImpact();
            await ref
                .read(taskControllerProvider)
                .deleteTask(task.id, dataGeneration: task.dataGeneration);
            ref.invalidate(tasksProvider);
            ref.invalidate(activeTasksProvider);
            ref.invalidate(archivedTasksProvider);
          } catch (_) {
            if (context.mounted) {
              AppFeedback.showSnackBar(
                context,
                AppLocalizations.of(context)!.taskDeleteError,
              );
            }
          }
        },
        onToggleArchived: (willBeArchived) async {
          try {
            HapticFeedback.selectionClick();
            if (willBeArchived) {
              await ref.read(taskControllerProvider).archiveTask(task);
            } else {
              await ref.read(taskControllerProvider).unarchiveTask(task);
            }
            ref.invalidate(tasksProvider);
            ref.invalidate(activeTasksProvider);
            ref.invalidate(archivedTasksProvider);
          } catch (_) {
            if (context.mounted) {
              AppFeedback.showSnackBar(
                context,
                willBeArchived
                    ? AppLocalizations.of(context)!.taskArchiveError
                    : AppLocalizations.of(context)!.taskUnarchiveError,
              );
            }
          }
        },
      ),
    );
  }
}

class _TaskFiltersSheet extends ConsumerStatefulWidget {
  const _TaskFiltersSheet({required this.initialFilters});

  final TaskFilters initialFilters;

  @override
  ConsumerState<_TaskFiltersSheet> createState() => _TaskFiltersSheetState();
}

class _TaskFiltersSheetState extends ConsumerState<_TaskFiltersSheet> {
  late TaskStatusFilter _status;
  Priority? _priority;
  String? _categoryId;
  bool _uncategorizedOnly = false;
  late TaskDateFilter _date;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    final filters = widget.initialFilters;
    _status = filters.status;
    _priority = filters.priority;
    _categoryId = filters.categoryId;
    _uncategorizedOnly = filters.uncategorizedOnly;
    _date = filters.date;
    _customStartDate = filters.customStartDate;
    _customEndDate = filters.customEndDate;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.maybeWhen(
      data: (items) => items,
      orElse: () => const <Category>[],
    );
    final hasCategoryData = categoriesAsync.hasValue;
    final validCategoryId =
        _categoryId != null &&
            categories.any((category) => category.id == _categoryId)
        ? _categoryId
        : null;
    final categoryValue = validCategoryId != null
        ? _CategoryOption.category(validCategoryId)
        : _uncategorizedOnly
        ? const _CategoryOption.uncategorized()
        : const _CategoryOption.all();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.taskFilterTitle,
                            style: AppTypography.headlineMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: strings.notesCloseFilters,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey('task-filter-status-${_status.name}'),
                      child: DropdownButtonFormField<TaskStatusFilter>(
                        key: const ValueKey('task-filter-status-dropdown'),
                        initialValue: _status,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.remindersStatus,
                        ),
                        items: TaskStatusFilter.values
                            .map(
                              (status) => DropdownMenuItem(
                                value: status,
                                child: Text(_statusLabel(status)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _status = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey(
                        'task-filter-priority-${_priority?.name ?? 'all'}',
                      ),
                      child: DropdownButtonFormField<Priority>(
                        key: const ValueKey('task-filter-priority-dropdown'),
                        initialValue: _priority,
                        isExpanded: true,
                        hint: Text(strings.taskAllPriorities),
                        decoration: InputDecoration(
                          labelText: strings.taskPriority,
                        ),
                        items: Priority.values
                            .map(
                              (priority) => DropdownMenuItem(
                                value: priority,
                                child: Text(_priorityLabel(priority)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          setState(() => _priority = value);
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey(
                        'task-filter-category-${categoryValue.kind.name}-'
                        '${categoryValue.categoryId ?? ''}',
                      ),
                      child: DropdownButtonFormField<_CategoryOption>(
                        key: const ValueKey('task-filter-category-dropdown'),
                        initialValue: categoryValue,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.taskCategory,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: const _CategoryOption.all(),
                            child: Text(strings.taskAllCategories),
                          ),
                          DropdownMenuItem(
                            value: const _CategoryOption.uncategorized(),
                            child: Text(strings.taskUncategorized),
                          ),
                          ...categories.map(
                            (category) => DropdownMenuItem(
                              value: _CategoryOption.category(category.id),
                              child: Text(category.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _categoryId = value.categoryId;
                            _uncategorizedOnly =
                                value.kind == _CategoryOptionKind.uncategorized;
                          });
                        },
                      ),
                    ),
                    categoriesAsync.when(
                      data: (_) => const SizedBox.shrink(),
                      loading: () => Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(strings.taskCategoriesLoading),
                      ),
                      error: (_, _) => Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          strings.taskCategoriesError,
                          style: AppTypography.bodySmall.copyWith(
                            color: context.appError,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey('task-filter-date-${_date.name}'),
                      child: DropdownButtonFormField<TaskDateFilter>(
                        key: const ValueKey('task-filter-date-dropdown'),
                        initialValue: _date,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.taskDueDate,
                        ),
                        items: TaskDateFilter.values
                            .map(
                              (date) => DropdownMenuItem(
                                value: date,
                                child: Text(_dateLabel(date)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value == null) return;
                          if (value == TaskDateFilter.custom) {
                            final previousDate = _date;
                            setState(() => _date = value);
                            _pickCustomRange(revertDate: previousDate);
                          } else {
                            setState(() => _date = value);
                          }
                        },
                      ),
                    ),
                    if (_date == TaskDateFilter.custom) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const ValueKey('task-filter-custom-date-range'),
                        onPressed: _pickCustomRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(_customRangeLabel(context)),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        TextButton(
                          key: const ValueKey('task-filter-clear-all'),
                          onPressed: _clearDraft,
                          child: Text(strings.clearAll),
                        ),
                        FilledButton(
                          key: const ValueKey('task-filter-apply'),
                          onPressed: () {
                            final categoryId =
                                hasCategoryData &&
                                    categories.every(
                                      (category) => category.id != _categoryId,
                                    )
                                ? null
                                : _categoryId;
                            Navigator.pop(
                              context,
                              TaskFilters(
                                status: _status,
                                priority: _priority,
                                categoryId: categoryId,
                                uncategorizedOnly:
                                    categoryId == null && _uncategorizedOnly,
                                date: _date,
                                customStartDate: _customStartDate,
                                customEndDate: _customEndDate,
                              ),
                            );
                          },
                          child: Text(strings.showResults),
                        ),
                      ],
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

  Future<void> _pickCustomRange({TaskDateFilter? revertDate}) async {
    final now = DateTime.now();
    final defaultFirstDate = DateTime(now.year - 20);
    final defaultLastDate = DateTime(now.year + 20, 12, 31);
    final firstDate =
        _customStartDate != null && _customStartDate!.isBefore(defaultFirstDate)
        ? _customStartDate!
        : defaultFirstDate;
    final lastDate =
        _customEndDate != null && _customEndDate!.isAfter(defaultLastDate)
        ? _customEndDate!
        : defaultLastDate;
    final selected = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: _customStartDate != null && _customEndDate != null
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : null,
    );
    if (!mounted) return;
    if (selected == null) {
      if (revertDate != null) {
        setState(() => _date = revertDate);
      }
      return;
    }
    setState(() {
      _date = TaskDateFilter.custom;
      _customStartDate = DateTime(
        selected.start.year,
        selected.start.month,
        selected.start.day,
      );
      _customEndDate = DateTime(
        selected.end.year,
        selected.end.month,
        selected.end.day,
      );
    });
  }

  String _customRangeLabel(BuildContext context) {
    final start = _customStartDate;
    final end = _customEndDate;
    if (start == null || end == null) {
      return AppLocalizations.of(context)!.chooseDateRange;
    }
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatMediumDate(start)} – '
        '${localizations.formatMediumDate(end)}';
  }

  void _clearDraft() {
    setState(() {
      _status = TaskStatusFilter.active;
      _priority = null;
      _categoryId = null;
      _uncategorizedOnly = false;
      _date = TaskDateFilter.any;
      _customStartDate = null;
      _customEndDate = null;
    });
  }

  String _statusLabel(TaskStatusFilter status) {
    switch (status) {
      case TaskStatusFilter.active:
        return AppLocalizations.of(context)!.remindersActive;
      case TaskStatusFilter.pending:
        return AppLocalizations.of(context)!.taskPending;
      case TaskStatusFilter.completed:
        return AppLocalizations.of(context)!.homeCompleted;
      case TaskStatusFilter.archived:
        return AppLocalizations.of(context)!.notesArchived;
    }
  }

  String _priorityLabel(Priority priority) {
    switch (priority) {
      case Priority.low:
        return _capitalize(AppLocalizations.of(context)!.priorityLow);
      case Priority.medium:
        return _capitalize(AppLocalizations.of(context)!.priorityMedium);
      case Priority.high:
        return _capitalize(AppLocalizations.of(context)!.priorityHigh);
      case Priority.urgent:
        return _capitalize(AppLocalizations.of(context)!.priorityUrgent);
    }
  }

  String _dateLabel(TaskDateFilter date) {
    switch (date) {
      case TaskDateFilter.any:
        return AppLocalizations.of(context)!.notesAnyDate;
      case TaskDateFilter.today:
        return AppLocalizations.of(context)!.notesToday;
      case TaskDateFilter.tomorrow:
        return AppLocalizations.of(context)!.remindersTomorrow;
      case TaskDateFilter.thisWeek:
        return AppLocalizations.of(context)!.remindersThisWeek;
      case TaskDateFilter.upcoming:
        return AppLocalizations.of(context)!.remindersUpcoming;
      case TaskDateFilter.overdue:
        return AppLocalizations.of(context)!.homeOverdue;
      case TaskDateFilter.custom:
        return AppLocalizations.of(context)!.notesCustomRange;
    }
  }

  String _capitalize(String value) =>
      value[0].toUpperCase() + value.substring(1);
}

enum _CategoryOptionKind { all, uncategorized, category }

class _CategoryOption {
  const _CategoryOption.all()
    : kind = _CategoryOptionKind.all,
      categoryId = null;

  const _CategoryOption.uncategorized()
    : kind = _CategoryOptionKind.uncategorized,
      categoryId = null;

  const _CategoryOption.category(this.categoryId)
    : kind = _CategoryOptionKind.category;

  final _CategoryOptionKind kind;
  final String? categoryId;

  @override
  bool operator ==(Object other) =>
      other is _CategoryOption &&
      other.kind == kind &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(kind, categoryId);
}

class _TaskPrioritySection extends StatelessWidget {
  const _TaskPrioritySection({
    required this.title,
    required this.tasks,
    required this.emptyText,
    required this.childBuilder,
  });

  final String title;
  final List<Task> tasks;
  final String emptyText;
  final Widget Function(Task task) childBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: AppTypography.headlineSmall),
            if (tasks.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: context.appSurfaceSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  '${tasks.length}',
                  style: AppTypography.labelSmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (tasks.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              emptyText,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tasks.length,
            itemBuilder: (context, index) => childBuilder(tasks[index]),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
