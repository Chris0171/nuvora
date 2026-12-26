import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Future<UserSettings> _currentSettings(Ref ref) async {
  final cached = ref.read(userSettingsProvider).valueOrNull;
  if (cached != null) return cached;
  return ref.read(userSettingsProvider.future);
}

class OnboardingRecovery {
  const OnboardingRecovery({
    required this.stage,
    this.taskId,
    this.reminderId,
    this.taskExists = false,
    this.reminderExists = false,
  });

  final OnboardingStage stage;
  final String? taskId;
  final String? reminderId;
  final bool taskExists;
  final bool reminderExists;
}

final onboardingRecoveryProvider = FutureProvider<OnboardingRecovery>((
  ref,
) async {
  final settings = await _currentSettings(ref);
  var stage = settings.onboardingStage;
  var taskExists = false;
  if ((stage == OnboardingStage.task || stage == OnboardingStage.taskReview) &&
      settings.onboardingTaskId != null) {
    final tasks = await ref.read(taskControllerProvider).loadTasks();
    taskExists = tasks.any((task) => task.id == settings.onboardingTaskId);
    if (stage == OnboardingStage.task && taskExists) {
      stage = OnboardingStage.reminder;
    }
  }
  var reminderExists = false;
  if ((stage == OnboardingStage.reminder ||
          stage == OnboardingStage.taskReview) &&
      settings.onboardingReminderId != null) {
    reminderExists =
        await ref
            .read(reminderControllerProvider)
            .getReminderById(settings.onboardingReminderId!) !=
        null;
  }
  return OnboardingRecovery(
    stage: stage,
    taskId: settings.onboardingTaskId,
    reminderId: settings.onboardingReminderId,
    taskExists: taskExists,
    reminderExists: reminderExists,
  );
});

final onboardingCreationProvider = Provider<OnboardingCreation>((ref) {
  return OnboardingCreation(ref);
});

class OnboardingCreation {
  OnboardingCreation(this.ref);

  final Ref ref;

  Future<bool> taskExists() async {
    final settings = await ref.read(settingsRepositoryProvider).getSettings();
    final id = settings.onboardingTaskId;
    if (id == null) return false;
    final tasks = await ref.read(taskControllerProvider).loadTasks();
    return tasks.any((task) => task.id == id);
  }

  Future<bool> reminderExists() async {
    final settings = await ref.read(settingsRepositoryProvider).getSettings();
    final id = settings.onboardingReminderId;
    if (id == null) return false;
    return await ref.read(reminderControllerProvider).getReminderById(id) !=
        null;
  }

  Future<void> createTask(Task task, {int dataGeneration = 0}) async {
    if (task.categoryId != null && task.dataGeneration != dataGeneration) {
      throw StaleDataException(task.dataGeneration, dataGeneration);
    }
    final id = await ref
        .read(userSettingsProvider.notifier)
        .reserveOnboardingEntity(task: true, dataGeneration: dataGeneration);
    final controller = ref.read(taskControllerProvider);
    final tasks = await controller.loadTasks();
    if (tasks.any((existing) => existing.id == id)) return;
    try {
      await controller.createTask(
        task.copyWith(id: id),
        expectedDataGeneration: dataGeneration,
      );
    } on TaskAlreadyExistsException {
      final currentTasks = await controller.loadTasks();
      if (currentTasks.any((existing) => existing.id == id)) return;
      final replacement = await ref
          .read(userSettingsProvider.notifier)
          .replaceOnboardingEntityReservation(
            task: true,
            expectedId: id,
            dataGeneration: dataGeneration,
          );
      final updatedTasks = await controller.loadTasks();
      if (updatedTasks.any((existing) => existing.id == replacement)) return;
      await controller.createTask(
        task.copyWith(id: replacement),
        expectedDataGeneration: dataGeneration,
      );
    }
  }

  Future<void> createReminder(
    Reminder reminder, {
    int dataGeneration = 0,
  }) async {
    if (reminder.relatedItemId != null &&
        reminder.dataGeneration != dataGeneration) {
      throw StaleDataException(reminder.dataGeneration, dataGeneration);
    }
    final id = await ref
        .read(userSettingsProvider.notifier)
        .reserveOnboardingEntity(task: false, dataGeneration: dataGeneration);
    final controller = ref.read(reminderControllerProvider);
    if (await controller.getReminderById(id) != null) return;
    try {
      await controller.createReminder(
        reminder.copyWith(id: id),
        expectedDataGeneration: dataGeneration,
      );
    } on ReminderAlreadyExistsException {
      if (await controller.getReminderById(id) != null) return;
      final replacement = await ref
          .read(userSettingsProvider.notifier)
          .replaceOnboardingEntityReservation(
            task: false,
            expectedId: id,
            dataGeneration: dataGeneration,
          );
      if (await controller.getReminderById(replacement) != null) return;
      await controller.createReminder(
        reminder.copyWith(id: replacement),
        expectedDataGeneration: dataGeneration,
      );
    }
  }

  Future<void> finishTaskStep({int dataGeneration = 0}) async {
    final settings = await ref.read(settingsRepositoryProvider).getSettings();
    final id = settings.onboardingTaskId;
    final tasks = id == null
        ? const <Task>[]
        : await ref.read(taskControllerProvider).loadTasks();
    await ref
        .read(userSettingsProvider.notifier)
        .updateOnboardingProgress(
          stage: OnboardingStage.reminder,
          dataGeneration: dataGeneration,
          clearMissingTaskId: id != null && !tasks.any((task) => task.id == id)
              ? id
              : null,
        );
  }

  Future<void> finishOnboarding({int dataGeneration = 0}) async {
    final settings = await ref.read(settingsRepositoryProvider).getSettings();
    final id = settings.onboardingReminderId;
    final reminder = id == null
        ? null
        : await ref.read(reminderControllerProvider).getReminderById(id);
    await ref
        .read(userSettingsProvider.notifier)
        .completeOnboarding(
          dataGeneration: dataGeneration,
          clearMissingReminderId: id != null && reminder == null ? id : null,
        );
  }
}
