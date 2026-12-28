import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

import '../../../support/noop_insights_snapshot_controller.dart';

class _Scheduler extends Fake implements ReminderNotificationScheduler {
  int calls = 0;
  @override
  Future<void> synchronize({bool forceReschedule = false}) async {
    calls++;
  }
}

class _Permissions extends Fake implements PermissionService {
  NotificationPermissionStatus value =
      NotificationPermissionStatus.notDetermined;
  @override
  Future<NotificationPermissionStatus> status() async => value;
}

class _SettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings();

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings value) async {
    settings = value;
  }
}

void main() {
  testWidgets('persisted language updates the channel without rescheduling', (
    tester,
  ) async {
    final oldPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initialize') return true;
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = oldPlatform;
    });
    final service = NotificationService();
    await service.updateChannelLanguage('es');
    await service.initialize();

    final repository = _SettingsRepository()
      ..settings = const UserSettings(language: 'es');
    final scheduler = _Scheduler();
    ProviderContainer createContainer() => ProviderContainer(
      overrides: [
        reminderNotificationSchedulerProvider.overrideWithValue(scheduler),
        permissionServiceProvider.overrideWithValue(_Permissions()),
        settingsRepositoryProvider.overrideWithValue(repository),
        insightsSnapshotControllerProvider.overrideWithValue(
          NoopInsightsSnapshotController(),
        ),
        tasksProvider.overrideWith((ref) async => []),
        notesProvider.overrideWith((ref) async => []),
        remindersProvider.overrideWith((ref) async => []),
      ],
    );
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(userSettingsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: first, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    final before = scheduler.calls;
    calls.clear();
    await first
        .read(settingsControllerProvider.notifier)
        .updateSettings(language: 'en');
    await tester.pumpAndSettle();
    expect(repository.settings.language, 'en');
    expect(scheduler.calls, before);
    expect(
      (calls
              .singleWhere((call) => call.method == 'createNotificationChannel')
              .arguments
          as Map)['name'],
      'Reminders',
    );
    expect(
      calls.any(
        (call) =>
            call.method == 'zonedSchedule' ||
            call.method == 'cancel' ||
            call.method == 'cancelAll',
      ),
      isFalse,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await service.updateChannelLanguage('es');
    calls.clear();
    final restarted = createContainer();
    addTearDown(restarted.dispose);
    await restarted.read(userSettingsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(
      (calls
              .singleWhere((call) => call.method == 'createNotificationChannel')
              .arguments
          as Map)['name'],
      'Reminders',
    );
    expect(
      calls.any(
        (call) =>
            call.method == 'zonedSchedule' ||
            call.method == 'cancel' ||
            call.method == 'cancelAll',
      ),
      isFalse,
    );
  });

  testWidgets('syncs at startup and after permission is recovered on resume', (
    tester,
  ) async {
    final scheduler = _Scheduler();
    final permissions = _Permissions();
    final settingsRepository = _SettingsRepository();
    final container = ProviderContainer(
      overrides: [
        reminderNotificationSchedulerProvider.overrideWithValue(scheduler),
        permissionServiceProvider.overrideWithValue(permissions),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        insightsSnapshotControllerProvider.overrideWithValue(
          NoopInsightsSnapshotController(),
        ),
        tasksProvider.overrideWith((ref) async => []),
        notesProvider.overrideWith((ref) async => []),
        remindersProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(scheduler.calls, 1);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(notificationsEnabled: false);
    await tester.pumpAndSettle();
    expect(settingsRepository.settings.notificationsEnabled, isFalse);
    expect(scheduler.calls, 2);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(notificationsEnabled: true);
    await tester.pumpAndSettle();
    expect(settingsRepository.settings.notificationsEnabled, isTrue);
    expect(scheduler.calls, 3);

    permissions.value = NotificationPermissionStatus.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(scheduler.calls, 4);
  });
}
