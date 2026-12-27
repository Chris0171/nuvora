import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.task});

  final Task task;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late Task _task;
  late Priority _selectedPriority;
  RepeatType _selectedRepeatType = RepeatType.none;
  String? _selectedCategoryId;
  DateTime? _selectedDueDate;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _titleController = TextEditingController(text: _task.title);
    _descriptionController = TextEditingController(
      text: _task.description ?? '',
    );
    _selectedPriority = _task.priority;
    _selectedRepeatType = _task.repeatType;
    _selectedCategoryId = _task.categoryId;
    _selectedDueDate = _task.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _titleController.text = _task.title;
      _descriptionController.text = _task.description ?? '';
      _selectedPriority = _normalizeEditablePriority(_task.priority);
      _selectedRepeatType = _task.repeatType;
      _selectedCategoryId = _task.categoryId;
      _selectedDueDate = _task.dueDate;
      _isEditing = true;
    });
  }

  void _handleStaleTask() {
    ref.invalidate(tasksProvider);
    ref.invalidate(activeTasksProvider);
    ref.invalidate(archivedTasksProvider);
    if (mounted) {
      AppFeedback.showSnackBar(
        context,
        AppLocalizations.of(context)!.taskStale,
      );
      Navigator.of(context).pop(false);
    }
  }

  void _cancelEditing() {
    setState(() {
      _isEditing = false;
    });
  }

  Priority _normalizeEditablePriority(Priority priority) {
    switch (priority) {
      case Priority.high:
      case Priority.medium:
      case Priority.low:
        return priority;
      case Priority.urgent:
        return Priority.high;
    }
  }

  String _priorityLabel(Priority priority) {
    final strings = AppLocalizations.of(context)!;
    switch (priority) {
      case Priority.high:
        return strings.priorityHigh[0].toUpperCase() +
            strings.priorityHigh.substring(1);
      case Priority.medium:
        return strings.priorityMedium[0].toUpperCase() +
            strings.priorityMedium.substring(1);
      case Priority.low:
        return strings.priorityLow[0].toUpperCase() +
            strings.priorityLow.substring(1);
      case Priority.urgent:
        return strings.priorityUrgent[0].toUpperCase() +
            strings.priorityUrgent.substring(1);
    }
  }

  String _repeatLabel(RepeatType repeatType) {
    switch (repeatType) {
      case RepeatType.none:
        return AppLocalizations.of(context)!.taskRepeatNone;
      case RepeatType.daily:
        return AppLocalizations.of(context)!.taskRepeatDaily;
      case RepeatType.weekly:
        return AppLocalizations.of(context)!.taskRepeatWeekly;
      case RepeatType.monthly:
        return AppLocalizations.of(context)!.taskRepeatMonthly;
    }
  }

  String _formatDate(DateTime value) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMd(locale).add_jm().format(value);
  }

  String _formatDueDate(DateTime value) {
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(value);
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initialDate =
        _selectedDueDate ?? DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 20),
      helpText: AppLocalizations.of(context)!.taskSelectDueDate,
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _selectedDueDate = DateTime(selected.year, selected.month, selected.day);
    });
  }

  void _clearDueDate() {
    setState(() {
      _selectedDueDate = null;
    });
  }

  void _openCreateReminder() {
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => CreateReminderScreen(
          relatedItemId: _task.id,
          relatedItemGeneration: _task.dataGeneration,
        ),
      ),
    );
  }

  String _categoryLabel(List<Category> categories, String? categoryId) {
    if (categoryId == null) {
      return AppLocalizations.of(context)!.taskNoCategory;
    }

    for (final category in categories) {
      if (category.id == categoryId) {
        return category.name;
      }
    }

    return AppLocalizations.of(context)!.taskNoCategory;
  }

  Future<Category?> _showCreateCategoryDialog() async {
    final controller = TextEditingController();
    String? errorText;

    final Category? result = await showDialog<Category>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(AppLocalizations.of(context)!.taskCreateCategory),
              content: TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.taskCategoryName,
                  errorText: errorText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = controller.text.trim();
                    if (name.isEmpty) {
                      setDialogState(() {
                        errorText = AppLocalizations.of(
                          context,
                        )!.taskCategoryNameRequired;
                      });
                      return;
                    }
                    Navigator.of(context).pop(Category(id: '', name: name));
                  },
                  child: Text(AppLocalizations.of(context)!.remindersCreate),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _openCategorySelector() async {
    final categories = await ref.read(categoriesProvider.future);
    if (!mounted) return;

    final selectedCategoryId = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(AppLocalizations.of(context)!.taskNoCategory),
                leading: _selectedCategoryId == null
                    ? Icon(Icons.check_circle, color: context.appPrimary)
                    : const Icon(Icons.circle_outlined),
                onTap: () => Navigator.of(context).pop('__none__'),
              ),
              ...categories.map(
                (category) => ListTile(
                  title: Text(category.name),
                  leading: _selectedCategoryId == category.id
                      ? Icon(Icons.check_circle, color: context.appPrimary)
                      : const Icon(Icons.circle_outlined),
                  onTap: () => Navigator.of(context).pop(category.id),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(AppLocalizations.of(context)!.taskCreateCategory),
                onTap: () => Navigator.of(context).pop('__create__'),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || selectedCategoryId == null) {
      return;
    }

    if (selectedCategoryId == '__none__') {
      setState(() {
        _selectedCategoryId = null;
      });
      return;
    }

    if (selectedCategoryId == '__create__') {
      final newCategory = await _showCreateCategoryDialog();
      if (newCategory == null) return;
      try {
        await ref.read(categoryControllerProvider).createCategory(newCategory);
        ref.invalidate(categoriesProvider);
        final refreshed = await ref.read(categoriesProvider.future);
        if (!mounted) return;
        final Category created = refreshed.firstWhere(
          (category) =>
              category.name.toLowerCase() == newCategory.name.toLowerCase(),
        );
        setState(() {
          _selectedCategoryId = created.id;
        });
      } catch (_) {
        if (mounted) {
          AppFeedback.showSnackBar(
            context,
            AppLocalizations.of(context)!.taskCreateCategoryError,
          );
        }
      }
      return;
    }

    setState(() {
      _selectedCategoryId = selectedCategoryId;
    });
  }

  String _dueDateLabel(DateTime? dueDate) {
    if (dueDate == null) {
      return AppLocalizations.of(context)!.homeNoDueDate;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);

    if (due == today) {
      return AppLocalizations.of(context)!.notesToday;
    }

    return _formatDueDate(dueDate);
  }

  bool _isOverdue(DateTime? dueDate) {
    if (dueDate == null || _task.isCompleted) {
      return false;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return due.isBefore(today);
  }

  Future<void> _toggleCompleted(bool value) async {
    try {
      await ref
          .read(taskControllerProvider)
          .markTaskAsCompleted(
            taskId: _task.id,
            isCompleted: value,
            dataGeneration: _task.dataGeneration,
          );
      ref.invalidate(tasksProvider);
      ref.invalidate(activeTasksProvider);
      ref.invalidate(archivedTasksProvider);
      if (!mounted) return;
      setState(() {
        _task = _task.copyWith(isCompleted: value, updatedAt: DateTime.now());
      });
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.taskUpdateError,
        );
      }
    }
  }

  Future<void> _toggleArchived() async {
    final bool willArchive = !_task.archived;
    try {
      if (!willArchive) {
        await ref.read(taskControllerProvider).unarchiveTask(_task);
      } else {
        await ref.read(taskControllerProvider).archiveTask(_task);
      }
      ref.invalidate(tasksProvider);
      ref.invalidate(activeTasksProvider);
      ref.invalidate(archivedTasksProvider);
      if (!mounted) return;
      setState(() {
        _task = _task.copyWith(
          archived: !_task.archived,
          updatedAt: DateTime.now(),
        );
      });
      AppFeedback.showSnackBar(
        context,
        willArchive
            ? AppLocalizations.of(context)!.taskArchived
            : AppLocalizations.of(context)!.taskUnarchived,
      );
    } on StaleDataException {
      _handleStaleTask();
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          willArchive
              ? AppLocalizations.of(context)!.taskArchiveError
              : AppLocalizations.of(context)!.taskUnarchiveError,
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    setState(() => _isSaving = true);

    final Task updatedTask = Task(
      id: _task.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      createdAt: _task.createdAt,
      updatedAt: _task.updatedAt,
      dueDate: _selectedDueDate,
      isCompleted: _task.isCompleted,
      priority: _selectedPriority,
      categoryId: _selectedCategoryId,
      repeatType: _selectedRepeatType,
      archived: _task.archived,
      deletedAt: _task.deletedAt,
      dataGeneration: _task.dataGeneration,
    );

    try {
      await ref.read(taskControllerProvider).updateTask(updatedTask);
      ref.invalidate(tasksProvider);
      ref.invalidate(activeTasksProvider);
      ref.invalidate(archivedTasksProvider);
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _task = updatedTask.copyWith(updatedAt: now);
        _isEditing = false;
      });
      AppFeedback.showSnackBar(
        context,
        AppLocalizations.of(context)!.taskUpdated,
      );
    } on StaleDataException {
      _handleStaleTask();
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.taskUpdateError,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.maybeWhen(
      data: (items) => items,
      orElse: () => const <Category>[],
    );
    final detailCategoryLabel = _categoryLabel(categories, _task.categoryId);
    final overdue = _isOverdue(_task.dueDate);
    final Widget bodyContent = _isEditing
        ? Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    strings.notesTitleField,
                    style: AppTypography.labelLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  label: strings.notesTitleField,
                  child: TextFormField(
                    key: const ValueKey('task-edit-title-field'),
                    controller: _titleController,
                    decoration: InputDecoration(
                      hintText: strings.taskTitleHint,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.notesTitleRequired;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ExcludeSemantics(
                  child: Text(
                    strings.remindersDescription,
                    style: AppTypography.labelLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  label: strings.remindersDescription,
                  child: TextFormField(
                    key: const ValueKey('task-edit-description-field'),
                    controller: _descriptionController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: strings.taskDescriptionHint,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(strings.taskPriority, style: AppTypography.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<Priority>(
                  key: const ValueKey('task-edit-priority-field'),
                  initialValue: _selectedPriority,
                  items: const [Priority.high, Priority.medium, Priority.low]
                      .map(
                        (priority) => DropdownMenuItem<Priority>(
                          value: priority,
                          child: Text(_priorityLabel(priority)),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (priority) {
                    if (priority == null) return;
                    setState(() => _selectedPriority = priority);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(strings.taskRepeat, style: AppTypography.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<RepeatType>(
                  key: const ValueKey('task-edit-repeat-field'),
                  initialValue: _selectedRepeatType,
                  items: RepeatType.values
                      .map(
                        (repeatType) => DropdownMenuItem<RepeatType>(
                          value: repeatType,
                          child: Text(_repeatLabel(repeatType)),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedRepeatType = value;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(strings.taskCategory, style: AppTypography.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  key: const ValueKey('task-edit-category-selector'),
                  onTap: _openCategorySelector,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      border: Border.all(color: context.appBorder),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _categoryLabel(categories, _selectedCategoryId),
                            key: const ValueKey('task-edit-category-label'),
                            style: AppTypography.bodyMedium.copyWith(
                              color: _selectedCategoryId == null
                                  ? context.appTextSecondary
                                  : context.appTextPrimary,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(strings.taskDueDate, style: AppTypography.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    border: Border.all(color: context.appBorder),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dueDateLabel(_selectedDueDate),
                          key: const ValueKey('task-edit-due-date-label'),
                          style: AppTypography.bodyMedium.copyWith(
                            color: _selectedDueDate == null
                                ? context.appTextSecondary
                                : context.appTextPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('task-edit-select-date-button'),
                        onPressed: _pickDueDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _selectedDueDate == null
                              ? strings.taskSelectDate
                              : strings.taskChangeDate,
                        ),
                      ),
                      if (_selectedDueDate != null)
                        IconButton(
                          key: const ValueKey('task-edit-clear-date-button'),
                          onPressed: _clearDueDate,
                          icon: const Icon(Icons.close),
                          tooltip: strings.taskRemoveDueDate,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _cancelEditing,
                        child: Text(strings.cancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveChanges,
                        child: _isSaving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(strings.taskSaveChanges),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_task.archived) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: context.appSurfaceSecondary,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Text(
                    strings.taskArchivedStatus,
                    key: const ValueKey('task-detail-archived-status'),
                    style: AppTypography.labelMedium.copyWith(
                      color: context.appTextSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(_task.title, style: AppTypography.displaySmall),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _task.description ?? strings.taskNoDescription,
                style: AppTypography.bodyMedium.copyWith(
                  color: context.appTextSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: context.appBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.taskPriorityValue(_priorityLabel(_task.priority)),
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(strings.taskRepeat, style: AppTypography.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _repeatLabel(_task.repeatType),
                      key: const ValueKey('task-detail-repeat-label'),
                      style: AppTypography.bodyMedium.copyWith(
                        color: _task.repeatType == RepeatType.none
                            ? context.appTextSecondary
                            : context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      strings.taskCategory,
                      style: AppTypography.labelMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      detailCategoryLabel,
                      key: const ValueKey('task-detail-category-label'),
                      style: AppTypography.bodyMedium.copyWith(
                        color: detailCategoryLabel == strings.taskNoCategory
                            ? context.appTextSecondary
                            : context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(strings.taskDueDate, style: AppTypography.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Text(
                          _dueDateLabel(_task.dueDate),
                          key: const ValueKey('task-detail-due-date-label'),
                          style: AppTypography.bodyMedium.copyWith(
                            color: overdue
                                ? context.appError
                                : context.appTextPrimary,
                          ),
                        ),
                        if (overdue) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: context.appError.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                            ),
                            child: Text(
                              strings.homeOverdue,
                              style: AppTypography.labelSmall.copyWith(
                                color: context.appError,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      strings.taskCreatedAt(_formatDate(_task.createdAt)),
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      strings.taskUpdatedAt(_formatDate(_task.updatedAt)),
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.homeCompleted),
                value: _task.isCompleted,
                onChanged: _toggleCompleted,
              ),
            ],
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.taskEdit : strings.taskDetail),
        actions: [
          if (!_isEditing)
            TextButton.icon(
              onPressed: () => _openCreateReminder(),
              icon: const Icon(Icons.add_alarm_outlined),
              label: Text(strings.taskReminder),
            ),
          if (!_isEditing)
            TextButton.icon(
              key: const ValueKey('task-detail-archive-toggle-button'),
              onPressed: _toggleArchived,
              icon: Icon(
                _task.archived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
              label: Text(
                _task.archived ? strings.taskUnarchive : strings.taskArchive,
              ),
            ),
          if (!_isEditing)
            TextButton.icon(
              onPressed: _startEditing,
              icon: const Icon(Icons.edit_outlined),
              label: Text(strings.taskEditAction),
            ),
        ],
      ),
      body: AppResponsiveFormScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: bodyContent,
        ),
      ),
    );
  }
}
