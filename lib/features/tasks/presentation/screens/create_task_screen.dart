import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class CreateTaskScreen extends ConsumerStatefulWidget {
  const CreateTaskScreen({super.key, this.initialDueDate, this.onCreate});

  final DateTime? initialDueDate;
  final Future<void> Function(Task task)? onCreate;

  @override
  ConsumerState<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends ConsumerState<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedCategoryId;
  int? _selectedCategoryGeneration;
  DateTime? _selectedDueDate;
  RepeatType _selectedRepeatType = RepeatType.none;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final date = widget.initialDueDate;
    if (date != null) {
      _selectedDueDate = DateTime(date.year, date.month, date.day);
    }
  }

  String _repeatLabel(RepeatType repeatType) {
    final strings = AppLocalizations.of(context)!;
    switch (repeatType) {
      case RepeatType.none:
        return strings.taskRepeatNone;
      case RepeatType.daily:
        return strings.taskRepeatDaily;
      case RepeatType.weekly:
        return strings.taskRepeatWeekly;
      case RepeatType.monthly:
        return strings.taskRepeatMonthly;
    }
  }

  String _categoryLabel(List<Category> categories) {
    if (_selectedCategoryId == null) {
      return AppLocalizations.of(context)!.taskNoCategory;
    }

    for (final category in categories) {
      if (category.id == _selectedCategoryId) {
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
        _selectedCategoryGeneration = null;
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
          _selectedCategoryGeneration = created.dataGeneration;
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
      _selectedCategoryGeneration = categories
          .firstWhere((category) => category.id == selectedCategoryId)
          .dataGeneration;
    });
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initialDate =
        _selectedDueDate ?? DateTime(now.year, now.month, now.day);
    final earliestDate = DateTime(now.year - 10);
    final latestDate = DateTime(now.year + 20);
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: initialDate.isBefore(earliestDate)
          ? initialDate
          : earliestDate,
      lastDate: initialDate.isAfter(latestDate) ? initialDate : latestDate,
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

  String _formatDueDate(DateTime date) {
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(date);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.lightImpact();

    final newTask = Task(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      createdAt: DateTime.now(),
      dueDate: _selectedDueDate,
      isCompleted: false,
      priority: Priority.medium,
      categoryId: _selectedCategoryId,
      dataGeneration: _selectedCategoryGeneration ?? 0,
      repeatType: _selectedRepeatType,
    );

    try {
      if (widget.onCreate != null) {
        await widget.onCreate!(newTask);
      } else {
        await ref.read(taskControllerProvider).createTask(newTask);
      }
      ref.invalidate(tasksProvider);
      ref.invalidate(activeTasksProvider);
      ref.invalidate(archivedTasksProvider);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on StaleDataException {
      ref.invalidate(categoriesProvider);
      if (mounted) {
        setState(() {
          _selectedCategoryId = null;
          _selectedCategoryGeneration = null;
        });
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.taskStaleCategory,
        );
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.taskSaveError,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.taskNew),
        titleTextStyle: AppTypography.headlineLarge,
      ),
      body: AppResponsiveFormScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title Field
                ExcludeSemantics(
                  child: Text(
                    strings.notesTitleField,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  label: strings.notesTitleField,
                  child: TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      hintText: strings.taskTitleHint,
                      prefixIcon: Icon(Icons.title, color: context.appPrimary),
                    ),
                    style: AppTypography.bodyMedium,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.notesTitleRequired;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Description Field
                ExcludeSemantics(
                  child: Text(
                    strings.remindersDescription,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  label: strings.remindersDescription,
                  child: TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      hintText: strings.taskDescriptionHint,
                      prefixIcon: Icon(
                        Icons.description,
                        color: context.appPrimary,
                      ),
                    ),
                    style: AppTypography.bodyMedium,
                    minLines: 3,
                    maxLines: 5,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  strings.taskRepeat,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<RepeatType>(
                  key: const ValueKey('create-task-repeat-field'),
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
                const SizedBox(height: AppSpacing.xl),
                Text(
                  strings.taskCategory,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                InkWell(
                  key: const ValueKey('create-task-category-selector'),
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
                            _categoryLabel(categories),
                            key: const ValueKey('create-task-category-label'),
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
                const SizedBox(height: AppSpacing.xl),
                Text(
                  strings.taskDueDate,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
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
                          _selectedDueDate == null
                              ? strings.homeNoDueDate
                              : _formatDueDate(_selectedDueDate!),
                          key: const ValueKey('create-task-due-date-label'),
                          style: AppTypography.bodyMedium.copyWith(
                            color: _selectedDueDate == null
                                ? context.appTextSecondary
                                : context.appTextPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('create-task-select-date-button'),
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
                          key: const ValueKey('create-task-clear-date-button'),
                          onPressed: _clearDueDate,
                          icon: const Icon(Icons.close),
                          tooltip: strings.taskRemoveDueDate,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveTask,
                    style: ElevatedButton.styleFrom(
                      elevation: _isSaving ? 0 : AppElevation.sm,
                      disabledBackgroundColor: context.appDisabledBackground,
                      disabledForegroundColor: context.appTextTertiary,
                    ),
                    child: AnimatedSwitcher(
                      duration: AppMotion.shortDuration,
                      switchInCurve: AppMotion.curve,
                      switchOutCurve: AppMotion.curve,
                      child: _isSaving
                          ? SizedBox(
                              key: const ValueKey('task-saving'),
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            )
                          : Text(
                              key: const ValueKey('task-create-label'),
                              strings.homeCreateTask,
                              style: AppTypography.labelLarge,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
