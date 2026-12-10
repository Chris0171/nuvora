import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

final reminderDataSourceProvider = Provider<SQLiteReminderDataSource>((ref) {
	return SQLiteReminderDataSource();
});

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
	return ReminderRepositoryImpl(
		dataSource: ref.read(reminderDataSourceProvider),
	);
});

final reminderNotificationSchedulerProvider = Provider<ReminderNotificationScheduler>((ref) {
	return ReminderNotificationScheduler(
		repository: ref.read(reminderRepositoryProvider),
		dataSource: ref.read(reminderDataSourceProvider),
		notifications: NotificationService(),
		permissions: ref.read(permissionServiceProvider),
		isNotificationsEnabled: () async =>
			(await ref.read(settingsRepositoryProvider).getSettings())
				.notificationsEnabled,
		tasks: ref.read(taskRepositoryProvider),
		notes: ref.read(noteRepositoryProvider),
	);
});

final reminderControllerProvider = Provider<ReminderController>((ref) {
	return ReminderController(
		repository: ref.read(reminderRepositoryProvider),
		synchronizeNotifications: ref.read(reminderNotificationSchedulerProvider).synchronize,
		currentTimeZone: NotificationService().currentTimeZone,
	);
});

final remindersProvider = FutureProvider<List<Reminder>>((ref) async {
	return ref.read(reminderControllerProvider).loadReminders();
});
