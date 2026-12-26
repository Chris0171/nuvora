import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/services/permission_service.dart';

class FirstReminderScreen extends ConsumerStatefulWidget {
  const FirstReminderScreen({
    super.key,
    required this.onFinish,
    this.onBack,
    this.onCreate,
    this.reminderExists,
    this.initialReminderCreated = false,
  });

  final Future<void> Function() onFinish;
  final Future<void> Function()? onBack;
  final Future<void> Function(Reminder reminder)? onCreate;
  final Future<bool> Function()? reminderExists;
  final bool initialReminderCreated;

  @override
  ConsumerState<FirstReminderScreen> createState() =>
      _FirstReminderScreenState();
}

class _FirstReminderScreenState extends ConsumerState<FirstReminderScreen> {
  bool _busy = false;
  bool _reminderCreated = false;
  String? _selectedTaskId;

  @override
  void initState() {
    super.initState();
    _reminderCreated = widget.initialReminderCreated;
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onFinish();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goBack() async {
    if (_busy || widget.onBack == null) return;
    setState(() => _busy = true);
    try {
      await widget.onBack!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createReminder() async {
    if (_busy || _reminderCreated) return;
    setState(() => _busy = true);
    try {
      if (widget.reminderExists != null && await widget.reminderExists!()) {
        if (mounted) {
          setState(() => _reminderCreated = true);
          await widget.onFinish();
        }
        return;
      }
      if (!mounted) return;
      final tasks = ref.read(activeTasksProvider).valueOrNull ?? [];
      final selectedTasks = tasks.where((task) => task.id == _selectedTaskId);
      final selectedTask = selectedTasks.isEmpty ? null : selectedTasks.first;
      final created = await Navigator.of(context).push<bool>(
        AppPageRoute<bool>(
          builder: (_) => CreateReminderScreen(
            relatedItemId: selectedTask?.id,
            relatedItemGeneration: selectedTask?.dataGeneration,
            initialDate: DateTime.now().add(const Duration(days: 1)),
            onCreate: widget.onCreate,
          ),
        ),
      );
      if (!mounted || created != true) return;
      setState(() => _reminderCreated = true);
      try {
        await ref
            .read(reminderNotificationSchedulerProvider)
            .synchronizeReportingFailures();
      } catch (error, stack) {
        const AppLogger(
          'FirstReminder',
        ).error('Could not synchronize reminder notifications', error, stack);
        if (mounted) {
          AppFeedback.showSnackBar(
            context,
            'Reminder saved, but some notifications could not be scheduled. '
            'Try again later.',
          );
        }
      }
      if (mounted) await widget.onFinish();
    } catch (error, stack) {
      const AppLogger(
        'FirstReminder',
      ).error('Could not recover the onboarding reminder', error, stack);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Could not recover the reminder. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestPermission() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final status = await ref.read(permissionServiceProvider).request();
      if (!mounted) return;
      ref.invalidate(notificationPermissionProvider);
      if (status != NotificationPermissionStatus.granted) {
        AppFeedback.showSnackBar(
          context,
          'Permission not granted. You can still save reminders.',
        );
      }
    } catch (error, stack) {
      const AppLogger(
        'FirstReminder',
      ).error('Could not request notification permission', error, stack);
      if (mounted) {
        ref.invalidate(notificationPermissionProvider);
        AppFeedback.showSnackBar(
          context,
          'Could not request permission. You can still save reminders.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(userSettingsProvider).valueOrNull;
    final permission = ref.watch(notificationPermissionProvider);
    final tasks = ref.watch(activeTasksProvider);
    return Scaffold(
      body: SafeArea(
        child: AppResponsiveFormScrollView(
          child: Padding(
            padding: EdgeInsets.all(AppResponsive.pagePadding(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.onBack != null)
                  PopScope(
                    canPop: false,
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop) unawaited(_goBack());
                    },
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: _busy ? null : _goBack,
                        tooltip: 'Back to first task',
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),
                Icon(
                  Icons.notifications_active_outlined,
                  size: 48,
                  color: context.appPrimary,
                  semanticLabel: 'Reminders',
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _reminderCreated
                      ? 'Your reminder is ready'
                      : 'Remember what matters',
                  textAlign: TextAlign.center,
                  style: AppTypography.displaySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _reminderCreated
                      ? 'Your reminder is saved. Finish setup to continue.'
                      : 'Create a reminder for a task or activity. '
                            'Notifications can help you remember at the right time.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (!_reminderCreated) ...[
                  if (settings?.notificationsEnabled == false)
                    const Text(
                      'Notifications are off in Settings. You can still save reminders.',
                    )
                  else
                    permission.when(
                      loading: () =>
                          const Text('Checking notification permission...'),
                      error: (error, stack) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Could not check notification permission. You can still save reminders.',
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => ref.invalidate(
                                    notificationPermissionProvider,
                                  ),
                            child: const Text('Retry permission check'),
                          ),
                        ],
                      ),
                      data: (status) {
                        final message = switch (status) {
                          NotificationPermissionStatus.granted =>
                            'Device notifications are allowed.',
                          NotificationPermissionStatus.unsupported =>
                            'Notifications are unavailable on this device.',
                          NotificationPermissionStatus.permanentlyDenied ||
                          NotificationPermissionStatus.restricted =>
                            'Device notifications are blocked. Check device settings to enable them.',
                          NotificationPermissionStatus.denied =>
                            'Device notifications are denied. You can still save reminders.',
                          _ =>
                            'Allow device notifications to receive reminder alerts. '
                                'You can save reminders without permission.',
                        };
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(message),
                            if (ref
                                .read(permissionServiceProvider)
                                .canRequest(status))
                              TextButton(
                                onPressed: _busy ? null : _requestPermission,
                                child: const Text('Allow notifications'),
                              ),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Only active reminders set for a future time can send alerts.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  tasks.when(
                    loading: () => const Text('Loading tasks...'),
                    error: (error, stack) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Could not load tasks. You can create a standalone reminder.',
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => ref.invalidate(activeTasksProvider),
                          child: const Text('Retry tasks'),
                        ),
                      ],
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return const Text(
                          'No task needed: create a standalone reminder.',
                        );
                      }
                      final selection =
                          items.any((task) => task.id == _selectedTaskId)
                          ? _selectedTaskId
                          : null;
                      return DropdownButtonFormField<String>(
                        key: ValueKey('first-reminder-task-$selection'),
                        initialValue: selection,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Link a task (optional)',
                          helperText:
                              'For a linked task, select Task as the reminder type.',
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('No linked task'),
                          ),
                          for (final task in items)
                            DropdownMenuItem<String>(
                              value: task.id,
                              child: Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) =>
                                  setState(() => _selectedTaskId = value),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton.icon(
                    onPressed: _busy ? null : _createReminder,
                    icon: const Icon(Icons.add_alert_outlined),
                    label: const Text('Create my first reminder'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _busy ? null : _finish,
                    child: const Text('Skip reminder'),
                  ),
                ] else
                  ElevatedButton(
                    onPressed: _busy ? null : _finish,
                    child: const Text('Finish setup'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
