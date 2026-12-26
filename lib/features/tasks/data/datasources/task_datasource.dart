import 'package:nuvora/features/tasks/domain/entities/task.dart';

abstract class TaskDataSource {
  Future<List<Task>> getTasks();
  Future<List<Task>> getTasksForExport();
  Future<List<Task>> getActiveTasks();
  Future<List<Task>> getArchivedTasks();
  Future<List<Task>> searchTasks(String query);
  Future<void> createTask(Task task, {int? expectedDataGeneration});
  Future<void> updateTask(Task task);
  Future<void> updateTaskCompletion({
    required String taskId,
    required bool isCompleted,
    int dataGeneration = 0,
  });
  Future<void> deleteTask(String taskId, {int dataGeneration = 0});
}
