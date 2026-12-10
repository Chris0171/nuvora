import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/services/permission_service.dart';

class _Scheduler extends Fake implements ReminderNotificationScheduler {
  int calls = 0;
  @override
  Future<void> synchronize({bool forceReschedule = false}) async { calls++; }
}

class _Permissions extends Fake implements PermissionService {
  NotificationPermissionStatus value = NotificationPermissionStatus.notDetermined;
  @override
  Future<NotificationPermissionStatus> status() async => value;
}

void main() {
  testWidgets('syncs at startup and after permission is recovered on resume', (tester) async {
    final scheduler = _Scheduler();
    final permissions = _Permissions();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        reminderNotificationSchedulerProvider.overrideWithValue(scheduler),
        permissionServiceProvider.overrideWithValue(permissions),
        tasksProvider.overrideWith((ref) async => []),
        notesProvider.overrideWith((ref) async => []),
      ],
      child: const MyApp(),
    ));
    await tester.pumpAndSettle();
    expect(scheduler.calls, 1);
    permissions.value = NotificationPermissionStatus.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(scheduler.calls, 2);
  });
}
