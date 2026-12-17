import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_data_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_notification_scheduler_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/services/notification_service.dart';

export 'reminder_data_provider.dart';
export 'reminder_notification_scheduler_provider.dart';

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
