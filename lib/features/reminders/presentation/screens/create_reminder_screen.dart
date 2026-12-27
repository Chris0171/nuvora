import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class CreateReminderScreen extends ConsumerStatefulWidget {
  const CreateReminderScreen({
    super.key,
    this.initialReminder,
    this.relatedItemId,
    this.relatedItemGeneration,
    this.initialDate,
    this.onCreate,
  });

  final Reminder? initialReminder;
  final String? relatedItemId;
  final int? relatedItemGeneration;
  final DateTime? initialDate;
  final Future<void> Function(Reminder reminder)? onCreate;

  @override
  ConsumerState<CreateReminderScreen> createState() =>
      _CreateReminderScreenState();
}

class _CreateReminderScreenState extends ConsumerState<CreateReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late ReminderType _selectedType;
  late bool _isActive;
  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.initialReminder != null;

  @override
  void initState() {
    super.initState();
    final reminder = widget.initialReminder;

    if (reminder != null) {
      // Edit mode: preload existing values
      _titleController = TextEditingController(text: reminder.title);
      _descriptionController = TextEditingController(
        text: reminder.description ?? '',
      );
      _selectedDate = DateTime(
        reminder.scheduledAt.year,
        reminder.scheduledAt.month,
        reminder.scheduledAt.day,
      );
      _selectedTime = TimeOfDay(
        hour: reminder.scheduledAt.hour,
        minute: reminder.scheduledAt.minute,
      );
      _selectedType = reminder.type;
      _isActive = reminder.isActive;
    } else {
      // Create mode: default values
      final now = DateTime.now();
      _titleController = TextEditingController();
      _descriptionController = TextEditingController();
      final date = widget.initialDate ?? now;
      _selectedDate = DateTime(date.year, date.month, date.day);
      _selectedTime = TimeOfDay.now();
      _selectedType = ReminderType.task;
      _isActive = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  DateTime _combineDateAndTime() {
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
  }

  String _formatDate(DateTime date) {
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  String _formatTime(TimeOfDay time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final earliestDate = DateTime(now.year - 1);
    final latestDate = DateTime(now.year + 10);
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _selectedDate.isBefore(earliestDate)
          ? _selectedDate
          : earliestDate,
      lastDate: _selectedDate.isAfter(latestDate) ? _selectedDate : latestDate,
      helpText: AppLocalizations.of(context)!.remindersSelectDate,
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _selectedDate = selected;
    });
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      helpText: AppLocalizations.of(context)!.remindersSelectTime,
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _selectedTime = selected;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.lightImpact();

    final scheduledAt = _combineDateAndTime();

    try {
      if (_isEditing) {
        // Edit mode: update existing reminder
        final reminder = widget.initialReminder!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          clearDescription: _descriptionController.text.trim().isEmpty,
          scheduledAt: scheduledAt,
          type: _selectedType,
          isActive: _isActive,
        );
        await ref.read(reminderControllerProvider).updateReminder(reminder);
      } else {
        // Create mode: create new reminder
        final now = DateTime.now();
        final reminder = Reminder(
          id: now.microsecondsSinceEpoch.toString(),
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          scheduledAt: scheduledAt,
          type: _selectedType,
          isActive: _isActive,
          relatedItemId: widget.relatedItemId,
          dataGeneration: widget.relatedItemGeneration ?? 0,
          createdAt: now,
        );
        if (widget.onCreate != null) {
          await widget.onCreate!(reminder);
        } else {
          await ref.read(reminderControllerProvider).createReminder(reminder);
        }
      }

      ref.invalidate(remindersProvider);
      if (mounted) Navigator.of(context).pop(true);
    } on StaleDataException {
      ref.invalidate(remindersProvider);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.remindersStale,
        );
        Navigator.of(context).pop(false);
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          _isEditing
              ? AppLocalizations.of(context)!.remindersUpdateError
              : AppLocalizations.of(context)!.remindersSaveError,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    if (!_isEditing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.remindersDeleteDialogTitle),
        content: Text(AppLocalizations.of(context)!.remindersDeleteQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              AppLocalizations.of(context)!.delete,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    HapticFeedback.lightImpact();

    try {
      await ref
          .read(reminderControllerProvider)
          .deleteReminder(
            widget.initialReminder!.id,
            dataGeneration: widget.initialReminder!.dataGeneration,
          );
      ref.invalidate(remindersProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.remindersDeleteError,
        );
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? strings.remindersEdit : strings.remindersCreateTitle,
        ),
        titleTextStyle: AppTypography.headlineLarge,
        actions: [
          if (_isSaving || _isDeleting)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          if (_isEditing && !_isDeleting)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _isDeleting ? null : _delete,
              tooltip: strings.remindersDeleteTooltip,
            ),
        ],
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
                      hintText: strings.remindersTitleHint,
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
                      hintText: strings.remindersDescriptionHint,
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
                // Date Picker
                Text(
                  strings.remindersDate,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(_formatDate(_selectedDate)),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Time Picker
                Text(
                  strings.remindersTime,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(_formatTime(_selectedTime)),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Type Selector
                Text(
                  strings.remindersType,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedButton<ReminderType>(
                  segments: <ButtonSegment<ReminderType>>[
                    ButtonSegment<ReminderType>(
                      value: ReminderType.task,
                      label: Text(strings.remindersTask),
                    ),
                    ButtonSegment<ReminderType>(
                      value: ReminderType.note,
                      label: Text(strings.remindersNote),
                    ),
                  ],
                  selected: <ReminderType>{_selectedType},
                  onSelectionChanged: (Set<ReminderType> newSelection) {
                    setState(() {
                      _selectedType = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                // Active Switch
                Text(
                  strings.remindersStatus,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                MergeSemantics(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.remindersActive,
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        activeThumbColor: context.appPrimary,
                        activeTrackColor: context.appPrimaryContainer,
                        onChanged: (value) {
                          setState(() => _isActive = value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (_isSaving || _isDeleting) ? null : _save,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(
                      _isSaving
                          ? strings.remindersSaving
                          : _isEditing
                          ? strings.remindersUpdate
                          : strings.remindersCreateTitle,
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
