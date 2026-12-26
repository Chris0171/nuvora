import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_data_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/application/restore_notification_reconciliation.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_data_provider.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

final reminderNotificationSchedulerProvider =
    Provider<ReminderNotificationScheduler>((ref) {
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
        restoreReconciliation: RestoreNotificationReconciliation(
          SQLiteTaskDataSource(),
        ),
      );
    });
