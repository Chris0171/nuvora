import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';

final taskDataSourceProvider = Provider<TaskDataSource>((ref) {
	return SQLiteTaskDataSource();
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
	return TaskRepositoryImpl(dataSource: ref.read(taskDataSourceProvider));
});

final taskControllerProvider = Provider<TaskController>((ref) {
	return TaskController(
		repository: ref.read(taskRepositoryProvider),
		synchronizeNotifications: ref.read(reminderNotificationSchedulerProvider).synchronize,
	);
});

final tasksProvider = FutureProvider<List<Task>>((ref) async {
	return ref.read(taskControllerProvider).loadTasks();
});

final activeTasksProvider = FutureProvider<List<Task>>((ref) async {
	return ref.read(taskControllerProvider).loadActiveTasks();
});

final archivedTasksProvider = FutureProvider<List<Task>>((ref) async {
	return ref.read(taskControllerProvider).loadArchivedTasks();
});
