import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_data_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_notification_scheduler_provider.dart';

export 'task_data_provider.dart';

final taskControllerProvider = Provider<TaskController>((ref) {
	return TaskController(
		repository: ref.read(taskRepositoryProvider),
		synchronizeNotifications:
			ref.read(reminderNotificationSchedulerProvider).synchronize,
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
