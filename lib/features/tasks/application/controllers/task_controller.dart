import 'dart:async';

import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';

class TaskController {
  TaskController({required this.repository, this.synchronizeNotifications});

  final TaskRepository repository;
  final Future<void> Function()? synchronizeNotifications;
  static const _log = AppLogger('TaskController');

  Future<void> _synchronizeReminders() async {
    if (synchronizeNotifications == null) return;
    try {
      await synchronizeNotifications!();
    } catch (error, stack) {
      _log.error(
        'Task saved but reminder synchronization failed',
        error,
        stack,
      );
    }
  }

  Future<List<Task>> loadTasks() async {
    return repository.getTasks();
  }

  Future<List<Task>> loadActiveTasks() async {
    return repository.getActiveTasks();
  }

  Future<List<Task>> loadArchivedTasks() async {
    return repository.getArchivedTasks();
  }

  Future<List<Task>> searchTasks(String query) async {
    return repository.searchTasks(query);
  }

  Future<void> createTask(Task task, {int? expectedDataGeneration}) async {
    await repository.createTask(
      task,
      expectedDataGeneration: expectedDataGeneration,
    );
    unawaited(_synchronizeReminders());
  }

  Future<void> updateTask(Task task) async {
    await repository.updateTask(task);
    unawaited(_synchronizeReminders());
  }

  Future<void> archiveTask(Task task) async {
    await repository.updateTask(
      task.copyWith(archived: true, deletedAt: task.deletedAt),
    );
    unawaited(_synchronizeReminders());
  }

  Future<void> unarchiveTask(Task task) async {
    await repository.updateTask(
      task.copyWith(archived: false, deletedAt: task.deletedAt),
    );
    unawaited(_synchronizeReminders());
  }

  Future<void> deleteTask(String taskId, {int dataGeneration = 0}) async {
    await repository.deleteTask(taskId, dataGeneration: dataGeneration);
    unawaited(_synchronizeReminders());
  }

  Future<void> markTaskAsCompleted({
    required String taskId,
    required bool isCompleted,
    int dataGeneration = 0,
  }) async {
    await repository.updateTaskCompletion(
      taskId: taskId,
      isCompleted: isCompleted,
      dataGeneration: dataGeneration,
    );
  }
}
