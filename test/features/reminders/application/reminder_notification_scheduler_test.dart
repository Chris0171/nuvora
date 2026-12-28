import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    hide Priority;
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/repositories/note_repository.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Notifications extends Fake implements NotificationService {
  final pending = <int, PendingNotificationRequest>{};
  final scheduled = <int>[];
  final scheduledTimes = <int, DateTime>{};
  final canceled = <int>[];
  bool failCancel = false;
  bool failSchedule = false;
  int? failAfter;
  String? zone = 'Europe/Madrid';
  String? failTitle;

  @override
  Future<String?> currentTimeZone() async => zone;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async =>
      pending.values.toList();

  @override
  Future<void> cancelNotification(int id) async {
    if (failCancel) throw StateError('cancel failed');
    canceled.add(id);
    pending.remove(id);
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    String? payload,
  }) async {
    if (failSchedule ||
        title == failTitle ||
        (failAfter != null && scheduled.length >= failAfter!)) {
      throw StateError('schedule failed');
    }
    scheduled.add(id);
    scheduledTimes[id] = scheduledDateTime;
    pending[id] = PendingNotificationRequest(id, title, body, payload);
  }
}

class _Permissions extends Fake implements PermissionService {
  NotificationPermissionStatus value = NotificationPermissionStatus.granted;
  bool fail = false;

  @override
  Future<NotificationPermissionStatus> status() async {
    if (fail) throw StateError('permission failure');
    return value;
  }
}

class _Tasks extends Fake implements TaskRepository {
  final items = <Task>[];

  @override
  Future<List<Task>> getTasks() async => List.of(items);

  @override
  Future<void> updateTask(Task task) async {
    items[items.indexWhere((item) => item.id == task.id)] = task;
  }

  @override
  Future<void> deleteTask(String taskId, {int dataGeneration = 0}) async {
    items.removeWhere((item) => item.id == taskId);
  }
}

class _Notes extends Fake implements NoteRepository {
  final items = <Note>[];
  @override
  Future<List<Note>> getNotes() async => List.of(items);
}

Reminder _reminder(String id, {DateTime? at, bool active = true}) => Reminder(
  id: id,
  title: 'Reminder $id',
  description: 'Details',
  scheduledAt: at ?? DateTime.now().add(const Duration(days: 1)),
  type: ReminderType.task,
  isActive: active,
  createdAt: DateTime.now(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  var sequence = 0;
  late SQLiteReminderDataSource dataSource;
  late ReminderRepositoryImpl repository;
  late _Notifications notifications;
  late _Permissions permissions;
  late ReminderNotificationScheduler scheduler;
  late ReminderController controller;
  late _Tasks tasks;
  var notificationsEnabled = true;
  Future<void>? lastSynchronization;

  Future<void> waitForMutationSync() async {
    final sync = lastSynchronization;
    lastSynchronization = null;
    expect(
      sync,
      isNotNull,
      reason: 'The controller must initiate synchronization',
    );
    await sync!;
  }

  setUp(() {
    lastSynchronization = null;
    notificationsEnabled = true;
    dataSource = SQLiteReminderDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: 'file:scheduling_${sequence++}?mode=memory&cache=shared',
    );
    repository = ReminderRepositoryImpl(dataSource: dataSource);
    notifications = _Notifications();
    permissions = _Permissions();
    tasks = _Tasks();
    scheduler = ReminderNotificationScheduler(
      repository: repository,
      dataSource: dataSource,
      notifications: notifications,
      permissions: permissions,
      isNotificationsEnabled: () async => notificationsEnabled,
      tasks: tasks,
      platform: TargetPlatform.android,
    );
    controller = ReminderController(
      repository: repository,
      synchronizeNotifications: () =>
          lastSynchronization = scheduler.synchronize(),
    );
  });

  test(
    'creates, updates, deactivates, reactivates and deletes with a stable ID',
    () async {
      await controller.createReminder(_reminder('1234567890123456'));
      await waitForMutationSync();
      var reminder = (await repository.getReminders()).single;
      expect(reminder.id, isNot('1234567890123456'));
      final id = notifications.pending.keys.single;
      expect(notifications.pending[id]!.title, reminder.title);
      expect(notifications.pending[id]!.body, reminder.description);
      expect(notifications.scheduledTimes[id], reminder.scheduledAt);
      expect(
        jsonDecode(notifications.pending[id]!.payload!)['id'],
        reminder.id,
      );

      reminder = reminder.copyWith(
        scheduledAt: reminder.scheduledAt.add(const Duration(hours: 2)),
      );
      await controller.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.canceled, [id]);
      expect(notifications.pending.keys, [id]);
      expect(notifications.scheduledTimes[id], reminder.scheduledAt);
      expect(
        jsonDecode(notifications.pending[id]!.payload!)['at'],
        reminder.scheduledAt.millisecondsSinceEpoch,
      );

      reminder = reminder.copyWith(title: 'Changed');
      await controller.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.pending[id]!.title, 'Changed');

      reminder = reminder.copyWith(description: 'Updated');
      await controller.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.pending[id]!.body, 'Updated');
      expect(notifications.canceled, [id, id, id]);
      await scheduler.synchronize();
      expect(notifications.scheduled, [id, id, id, id]);

      reminder = reminder.copyWith(clearDescription: true);
      await controller.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.pending[id]!.body, isEmpty);

      await controller.setReminderActive(
        reminderId: reminder.id,
        isActive: false,
      );
      await waitForMutationSync();
      expect(notifications.pending, isEmpty);
      await controller.setReminderActive(
        reminderId: reminder.id,
        isActive: true,
      );
      await waitForMutationSync();
      expect(notifications.pending.keys, [id]);
      await controller.deleteReminder(reminder.id);
      await waitForMutationSync();
      expect(notifications.pending, isEmpty);
    },
  );

  test(
    'does not schedule past or inactive reminders, but schedules on activation',
    () async {
      await controller.createReminder(
        _reminder(
          'past',
          at: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );
      await waitForMutationSync();
      await controller.createReminder(_reminder('inactive', active: false));
      await waitForMutationSync();
      expect(notifications.pending, isEmpty);
      await controller.setReminderActive(
        reminderId: 'inactive',
        isActive: true,
      );
      await waitForMutationSync();
      expect(notifications.pending, hasLength(1));
    },
  );

  test('moving a reminder to the past cancels only its notification', () async {
    await controller.createReminder(_reminder('changed'));
    await waitForMutationSync();
    final changedId = notifications.pending.keys.single;
    await controller.createReminder(_reminder('other'));
    await waitForMutationSync();
    final otherId = notifications.pending.keys.singleWhere(
      (id) => id != changedId,
    );

    final reminder = (await repository.getReminderById('changed'))!;
    await controller.updateReminder(
      reminder.copyWith(
        scheduledAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    );
    await waitForMutationSync();

    expect(notifications.pending.keys, [otherId]);
    expect(notifications.canceled, [changedId]);
  });

  test(
    'reconciles persisted reminders and avoids duplicating unchanged notifications',
    () async {
      await repository.createReminder(_reminder('existing'));
      await Future.wait([
        scheduler.synchronize(),
        scheduler.synchronize(),
        scheduler.synchronize(),
      ]);
      expect(notifications.pending, hasLength(1));
      expect(notifications.scheduled, hasLength(1));
      final id = notifications.pending.keys.single;
      final recreated = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        platform: TargetPlatform.android,
      );
      await recreated.synchronize();
      expect(notifications.pending.keys, [id]);
      expect(notifications.scheduled, hasLength(1));
    },
  );

  test('preserves unrelated notifications even on ID collision', () async {
    notifications.pending[1000000000] = const PendingNotificationRequest(
      1000000000,
      'Other',
      'Other',
      'other',
    );
    await controller.createReminder(_reminder('one'));
    await scheduler.synchronize();
    expect(notifications.pending.keys, containsAll([1000000000, 1000000001]));
    await controller.deleteReminder('one');
    await scheduler.synchronize();
    expect(notifications.pending.keys, [1000000000]);
    expect(notifications.canceled, isNot(contains(1000000000)));
  });

  test(
    'reassigns an existing ID if another notification has occupied it',
    () async {
      await controller.createReminder(_reminder('one'));
      await scheduler.synchronize();
      final oldId = notifications.pending.keys.single;
      notifications.pending[oldId] = PendingNotificationRequest(
        oldId,
        'Other',
        'Other',
        'foreign',
      );
      await scheduler.synchronize();
      expect(notifications.pending[oldId]!.payload, 'foreign');
      expect(notifications.pending, hasLength(2));
      expect((await dataSource.getNotificationIds())['one'], isNot(oldId));
      expect(notifications.canceled, isNot(contains(oldId)));
    },
  );

  test(
    'forced reconciliation replaces cached alarms after platform changes',
    () async {
      await controller.createReminder(_reminder('one'));
      await scheduler.synchronize();
      final id = notifications.pending.keys.single;
      await scheduler.synchronize(forceReschedule: true);
      expect(notifications.canceled, [id]);
      expect(notifications.scheduled, [id, id]);
      expect(notifications.pending.keys, [id]);
    },
  );

  test(
    'keeps CRUD working without permission and syncs when granted again',
    () async {
      permissions.value = NotificationPermissionStatus.denied;
      await controller.createReminder(_reminder('no-permission'));
      await scheduler.synchronize();
      expect(await repository.getReminderById('no-permission'), isNotNull);
      expect(notifications.pending, isEmpty);
      permissions.value = NotificationPermissionStatus.granted;
      await scheduler.synchronize();
      expect(notifications.pending, hasLength(1));
      permissions.value = NotificationPermissionStatus.permanentlyDenied;
      await scheduler.synchronize();
      expect(notifications.pending, isEmpty);
      permissions.value = NotificationPermissionStatus.granted;
      await scheduler.synchronize();
      expect(notifications.pending, hasLength(1));
    },
  );

  test(
    'pauses and restores reminders without changing saved reminders',
    () async {
      await controller.createReminder(_reminder('paused'));
      await waitForMutationSync();
      final before = (await repository.getReminderById('paused'))!;
      final notificationId = notifications.pending.keys.single;

      notificationsEnabled = false;
      await scheduler.synchronize();
      expect(notifications.pending, isEmpty);
      expect(notifications.canceled, [notificationId]);
      final paused = await repository.getReminderById('paused');
      expect(paused?.title, before.title);
      expect(paused?.scheduledAt, before.scheduledAt);
      expect(paused?.isActive, before.isActive);

      notificationsEnabled = true;
      await scheduler.synchronize();
      expect(notifications.pending.keys, [notificationId]);
      expect(notifications.scheduled, [notificationId, notificationId]);
      await scheduler.synchronize();
      expect(notifications.scheduled, [notificationId, notificationId]);
    },
  );

  test(
    'reports cancellation failures when notifications are disabled',
    () async {
      await controller.createReminder(_reminder('cancel-failure'));
      await waitForMutationSync();
      notificationsEnabled = false;
      notifications.failCancel = true;

      await expectLater(scheduler.synchronize(), throwsStateError);
      expect(notifications.pending, hasLength(1));
      expect(await repository.getReminderById('cancel-failure'), isNotNull);
    },
  );

  test(
    'opt-in reporting exposes scheduling failures without losing reminders',
    () async {
      notifications.failSchedule = true;
      await controller.createReminder(_reminder('onboarding-failure'));
      await waitForMutationSync();
      await expectLater(
        scheduler.synchronizeReportingFailures(),
        throwsStateError,
      );
      expect(await repository.getReminderById('onboarding-failure'), isNotNull);
      notifications.failSchedule = false;
      await scheduler.synchronizeReportingFailures();
      expect(notifications.pending, hasLength(1));
      await scheduler.synchronizeReportingFailures();
      expect(notifications.scheduled, hasLength(1));
    },
  );

  test(
    'preserves saved changes and retries after notification failures',
    () async {
      notifications.failSchedule = true;
      await controller.createReminder(_reminder('failure'));
      await scheduler.synchronize();
      expect(await repository.getReminderById('failure'), isNotNull);
      expect(notifications.pending, isEmpty);
      notifications.failSchedule = false;
      await scheduler.synchronize();
      final id = notifications.pending.keys.single;
      notifications.failCancel = true;
      final updated = (await repository.getReminderById(
        'failure',
      ))!.copyWith(title: 'New title');
      await controller.updateReminder(updated);
      await scheduler.synchronize();
      expect((await repository.getReminderById('failure'))!.title, 'New title');
      expect(notifications.pending[id]!.title, isNot('New title'));
      notifications.failCancel = false;
      await scheduler.synchronize();
      expect(notifications.pending[id]!.title, 'New title');
      permissions.fail = true;
      await controller.deleteReminder('failure');
      await expectLater(scheduler.synchronize(), throwsStateError);
      expect(await repository.getReminderById('failure'), isNull);
      permissions.fail = false;
      await scheduler.synchronize();
      expect(notifications.pending, isEmpty);
    },
  );

  test(
    'recurring reminders preserve wall time through the spring DST gap',
    () async {
      final now = DateTime.utc(2026, 3, 28);
      final recurring = Reminder(
        id: 'daily',
        title: 'Daily',
        description: 'Details',
        scheduledAt: DateTime.utc(2026, 3, 28, 1, 30),
        timeZone: 'Europe/Madrid',
        relatedItemId: 'task',
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      tasks.items.add(
        Task(
          id: 'task',
          title: 'Task',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.daily,
        ),
      );
      for (var i = 0; i < 60; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      await repository.createReminder(recurring);
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );

      await iosScheduler.synchronize();
      final dates =
          notifications.pending.keys
              .where(notifications.scheduledTimes.containsKey)
              .map((id) => notifications.scheduledTimes[id]!.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 3, 28, 1, 30),
        DateTime.utc(2026, 3, 29, 1),
        DateTime.utc(2026, 3, 30, 0, 30),
        DateTime.utc(2026, 3, 31, 0, 30),
      ]);
      final ids = notifications.pending.keys.toSet();
      await iosScheduler.synchronize();
      expect(notifications.pending.keys.toSet(), ids);
      expect(notifications.scheduled, hasLength(4));
      final recreated = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      await recreated.synchronize();
      expect(notifications.pending.keys.toSet(), ids);
      expect(notifications.scheduled, hasLength(4));
    },
  );

  for (final language in ['es', 'en']) {
    test(
      'preserves pending one-time and recurring content when channel language changes from $language',
      () async {
        final oldPlatform = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        const channel = MethodChannel(
          'dexterous.com/flutter/local_notifications',
        );
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final calls = <MethodCall>[];
        final pending = <int, Map<String, Object?>>{
          for (var id = 1; id <= 497; id++)
            id: {
              'id': id,
              'title': 'Foreign',
              'body': '',
              'payload': 'foreign',
            },
        };
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'initialize' ||
              call.method == 'canScheduleExactNotifications') {
            return true;
          }
          if (call.method == 'pendingNotificationRequests') {
            return pending.values.toList();
          }
          if (call.method == 'zonedSchedule') {
            final args = call.arguments as Map;
            final id = args['id'] as int;
            pending[id] = {
              'id': id,
              'title': args['title'],
              'body': args['body'],
              'payload': args['payload'],
            };
          }
          if (call.method == 'cancel') {
            pending.remove((call.arguments as Map)['id']);
          }
          return null;
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(channel, null);
          debugDefaultTargetPlatformOverride = oldPlatform;
        });
        final service = NotificationService();
        await service.updateChannelLanguage(language);
        await service.initialize();
        final now = DateTime.now().toUtc();
        tasks.items.add(
          Task(
            id: 'repeating-task',
            title: 'User task',
            createdAt: now,
            isCompleted: false,
            priority: Priority.medium,
            repeatType: RepeatType.daily,
          ),
        );
        final at = now.add(const Duration(days: 1));
        for (final id in ['single', 'recurring']) {
          await repository.createReminder(
            Reminder(
              id: id,
              title: 'Mi título / My title',
              description: 'Texto del usuario / User text',
              scheduledAt: at,
              timeZone: 'UTC',
              relatedItemId: id == 'recurring' ? 'repeating-task' : null,
              type: ReminderType.task,
              isActive: true,
              createdAt: now,
            ),
          );
        }
        final realScheduler = ReminderNotificationScheduler(
          repository: repository,
          dataSource: dataSource,
          notifications: service,
          permissions: permissions,
          tasks: tasks,
          platform: TargetPlatform.android,
          clock: () => now,
        );
        calls.clear();
        await realScheduler.synchronizeReportingFailures();
        final schedules = calls
            .where((call) => call.method == 'zonedSchedule')
            .toList();
        expect(schedules, hasLength(3));
        final ids = <int>{};
        final times = <String>{};
        for (final call in schedules) {
          final args = call.arguments as Map;
          final details = args['platformSpecifics'] as Map;
          ids.add(args['id'] as int);
          times.add(args['scheduledDateTimeISO8601'] as String);
          expect(args['title'], 'Mi título / My title');
          expect(args['body'], 'Texto del usuario / User text');
          expect(
            details['channelName'],
            language == 'es' ? 'Recordatorios' : 'Reminders',
          );
        }
        expect(ids, hasLength(3));
        expect(times, hasLength(2));
        final before = Map<int, Map<String, Object?>>.from(pending);
        calls.clear();
        await service.updateChannelLanguage(language == 'es' ? 'en' : 'es');
        await realScheduler.synchronizeReportingFailures();
        expect(pending, before);
        expect(
          calls.any(
            (call) =>
                call.method == 'zonedSchedule' ||
                call.method == 'cancel' ||
                call.method == 'cancelAll',
          ),
          isFalse,
        );
      },
    );
  }

  test(
    'recurring reminders choose the first occurrence in the autumn DST overlap',
    () async {
      final now = DateTime.utc(2026, 10, 24);
      tasks.items.add(
        Task(
          id: 'task',
          title: 'Task',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.daily,
        ),
      );
      for (var i = 0; i < 61; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      await repository.createReminder(
        Reminder(
          id: 'daily',
          title: 'Daily',
          scheduledAt: DateTime.utc(2026, 10, 24, 0, 30),
          timeZone: 'Europe/Madrid',
          relatedItemId: 'task',
          type: ReminderType.task,
          isActive: true,
          createdAt: now,
        ),
      );
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );

      await iosScheduler.synchronize();
      final dates =
          notifications.scheduledTimes.values
              .map((date) => date.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 10, 24, 0, 30),
        DateTime.utc(2026, 10, 25, 0, 30),
        DateTime.utc(2026, 10, 26, 1, 30),
      ]);
    },
  );

  test('monthly recurrence follows task clamping across a leap year', () async {
    final now = DateTime.utc(2024, 1, 1);
    tasks.items.add(
      Task(
        id: 'task',
        title: 'Task',
        createdAt: now,
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.monthly,
      ),
    );
    for (var i = 0; i < 61; i++) {
      notifications.pending[i] = PendingNotificationRequest(
        i,
        'Other',
        '',
        'foreign',
      );
    }
    await repository.createReminder(
      Reminder(
        id: 'monthly',
        title: 'Monthly',
        scheduledAt: DateTime.utc(2024, 1, 31, 9),
        timeZone: 'UTC',
        relatedItemId: 'task',
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      ),
    );
    final iosScheduler = ReminderNotificationScheduler(
      repository: repository,
      dataSource: dataSource,
      notifications: notifications,
      permissions: permissions,
      tasks: tasks,
      platform: TargetPlatform.iOS,
      clock: () => now,
    );

    await iosScheduler.synchronize();
    final dates =
        notifications.scheduledTimes.values.map((date) => date.toUtc()).toList()
          ..sort();
    expect(dates, [
      DateTime.utc(2024, 1, 31, 9),
      DateTime.utc(2024, 2, 29, 9),
      DateTime.utc(2024, 3, 29, 9),
    ]);
  });

  test(
    'does not extrapolate recurring DST rules beyond bundled zone data',
    () async {
      final now = DateTime.utc(2037, 12, 30);
      tasks.items.add(
        Task(
          id: 'task',
          title: 'Task',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.daily,
        ),
      );
      for (var i = 0; i < 61; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      await repository.createReminder(
        Reminder(
          id: 'daily',
          title: 'Daily',
          scheduledAt: DateTime.utc(2037, 12, 31, 9),
          timeZone: 'Europe/Madrid',
          relatedItemId: 'task',
          type: ReminderType.task,
          isActive: true,
          createdAt: now,
        ),
      );
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      await iosScheduler.synchronize();
      expect(notifications.scheduledTimes.values.map((date) => date.toUtc()), [
        DateTime.utc(2037, 12, 31, 9),
      ]);
    },
  );

  test(
    'task recurrence changes and reminder lifecycle reconcile occurrence notifications',
    () async {
      final now = DateTime.utc(2026, 12, 1);
      var task = Task(
        id: 'task',
        title: 'Task',
        createdAt: now,
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.daily,
      );
      tasks.items.add(task);
      for (var i = 0; i < 61; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        notes: _Notes(),
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      Future<void>? lastTaskSync;
      final taskController = TaskController(
        repository: tasks,
        synchronizeNotifications: () =>
            lastTaskSync = iosScheduler.synchronize(),
      );
      final reminderController = ReminderController(
        repository: repository,
        synchronizeNotifications: () =>
            lastSynchronization = iosScheduler.synchronize(),
      );
      var reminder = Reminder(
        id: 'daily',
        title: 'Daily',
        scheduledAt: DateTime.utc(2026, 11, 30, 9),
        timeZone: 'UTC',
        relatedItemId: 'task',
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      await reminderController.createReminder(reminder);
      await waitForMutationSync();
      var dates =
          notifications.pending.keys
              .where(notifications.scheduledTimes.containsKey)
              .map((id) => notifications.scheduledTimes[id]!.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 12, 1, 9),
        DateTime.utc(2026, 12, 2, 9),
        DateTime.utc(2026, 12, 3, 9),
      ]);

      task = task.copyWith(repeatType: RepeatType.weekly);
      await taskController.updateTask(task);
      expect(lastTaskSync, isNotNull);
      await lastTaskSync!;
      dates =
          notifications.pending.keys
              .where(notifications.scheduledTimes.containsKey)
              .map((id) => notifications.scheduledTimes[id]!.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 12, 7, 9),
        DateTime.utc(2026, 12, 14, 9),
        DateTime.utc(2026, 12, 21, 9),
      ]);

      await reminderController.setReminderActive(
        reminderId: reminder.id,
        isActive: false,
      );
      await waitForMutationSync();
      expect(notifications.pending, hasLength(61));
      await reminderController.setReminderActive(
        reminderId: reminder.id,
        isActive: true,
      );
      await waitForMutationSync();
      expect(notifications.pending, hasLength(64));
      reminder = (await repository.getReminderById(reminder.id))!.copyWith(
        title: 'Updated',
        scheduledAt: DateTime.utc(2026, 11, 30, 10),
      );
      await reminderController.updateReminder(reminder);
      await waitForMutationSync();
      expect(
        notifications.pending.values.where((item) => item.title == 'Updated'),
        hasLength(3),
      );
      dates =
          notifications.pending.keys
              .where(notifications.scheduledTimes.containsKey)
              .map((id) => notifications.scheduledTimes[id]!.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 12, 7, 10),
        DateTime.utc(2026, 12, 14, 10),
        DateTime.utc(2026, 12, 21, 10),
      ]);
      reminder = (await repository.getReminderById(
        reminder.id,
      ))!.copyWith(archived: true);
      await reminderController.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.pending, hasLength(61));
      reminder = reminder.copyWith(archived: false);
      await reminderController.updateReminder(reminder);
      await waitForMutationSync();
      expect(notifications.pending, hasLength(64));
      await taskController.deleteTask(task.id);
      await lastTaskSync!;
      expect(notifications.pending, hasLength(61));
    },
  );

  test(
    'recurring reminders recover permission and cancel when deleted',
    () async {
      final now = DateTime.utc(2026, 12, 31);
      tasks.items.add(
        Task(
          id: 'task',
          title: 'Task',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.daily,
        ),
      );
      for (var i = 0; i < 61; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      final reminderController = ReminderController(
        repository: repository,
        synchronizeNotifications: () =>
            lastSynchronization = iosScheduler.synchronize(),
      );
      permissions.value = NotificationPermissionStatus.denied;
      await reminderController.createReminder(
        Reminder(
          id: 'daily',
          title: 'Daily',
          scheduledAt: DateTime.utc(2026, 12, 31, 9),
          relatedItemId: 'task',
          type: ReminderType.task,
          isActive: true,
          createdAt: now,
        ),
      );
      await waitForMutationSync();
      expect(await repository.getReminderById('daily'), isNotNull);
      expect(notifications.pending, hasLength(61));
      permissions.value = NotificationPermissionStatus.granted;
      await iosScheduler.synchronize();
      expect(
        (await repository.getReminderById('daily'))!.timeZone,
        'Europe/Madrid',
      );
      final dates =
          notifications.pending.keys
              .where(notifications.scheduledTimes.containsKey)
              .map((id) => notifications.scheduledTimes[id]!.toUtc())
              .toList()
            ..sort();
      expect(dates, [
        DateTime.utc(2026, 12, 31, 9),
        DateTime.utc(2027, 1, 1, 9),
        DateTime.utc(2027, 1, 2, 9),
      ]);
      await reminderController.deleteReminder('daily');
      await waitForMutationSync();
      expect(notifications.pending, hasLength(61));
    },
  );

  test(
    'a note link stays one-off even when the reminder type says task',
    () async {
      final notes = _Notes();
      final now = DateTime.now();
      notes.items.add(
        Note(
          id: 'note',
          title: 'Note',
          content: 'Content',
          createdAt: now,
          isPinned: false,
        ),
      );
      final linked = _reminder('note-reminder').copyWith(relatedItemId: 'note');
      await repository.createReminder(linked);
      final linkedScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        notes: notes,
        platform: TargetPlatform.iOS,
      );
      await linkedScheduler.synchronize();
      expect(notifications.pending, hasLength(1));
      expect(
        notifications.scheduledTimes.values.single.millisecondsSinceEpoch,
        linked.scheduledAt.millisecondsSinceEpoch,
      );
    },
  );

  test(
    'rolls back newly scheduled occurrences after a scheduling failure',
    () async {
      final now = DateTime.utc(2026, 12, 1);
      tasks.items.add(
        Task(
          id: 'task',
          title: 'Task',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.daily,
        ),
      );
      for (var i = 0; i < 61; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      await repository.createReminder(
        Reminder(
          id: 'daily',
          title: 'Daily',
          scheduledAt: DateTime.utc(2026, 12, 2, 9),
          timeZone: 'UTC',
          relatedItemId: 'task',
          type: ReminderType.task,
          isActive: true,
          createdAt: now,
        ),
      );
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      notifications.failAfter = 1;
      await iosScheduler.synchronize();
      expect(notifications.pending, hasLength(61));
      notifications.failAfter = null;
      await iosScheduler.synchronize();
      expect(notifications.pending, hasLength(64));
    },
  );

  test(
    'a scheduling failure does not block another recurring reminder',
    () async {
      final now = DateTime.utc(2026, 12, 1);
      for (final id in ['a', 'b']) {
        tasks.items.add(
          Task(
            id: id,
            title: id,
            createdAt: now,
            isCompleted: false,
            priority: Priority.medium,
            repeatType: RepeatType.daily,
          ),
        );
        await repository.createReminder(
          Reminder(
            id: id,
            title: id,
            scheduledAt: DateTime.utc(2026, 12, 2, 9),
            timeZone: 'UTC',
            relatedItemId: id,
            type: ReminderType.task,
            isActive: true,
            createdAt: now,
          ),
        );
      }
      for (var i = 0; i < 62; i++) {
        notifications.pending[i] = PendingNotificationRequest(
          i,
          'Other',
          '',
          'foreign',
        );
      }
      notifications.failTitle = 'a';
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        tasks: tasks,
        platform: TargetPlatform.iOS,
        clock: () => now,
      );
      await iosScheduler.synchronize();
      expect(
        notifications.pending.values.where((item) => item.title == 'a'),
        isEmpty,
      );
      expect(
        notifications.pending.values.where((item) => item.title == 'b'),
        hasLength(1),
      );
    },
  );

  test(
    'on iOS schedules the earliest reminders within remaining system capacity',
    () async {
      final iosScheduler = ReminderNotificationScheduler(
        repository: repository,
        dataSource: dataSource,
        notifications: notifications,
        permissions: permissions,
        platform: TargetPlatform.iOS,
      );
      notifications.pending[7] = const PendingNotificationRequest(
        7,
        'Other',
        '',
        'other',
      );
      final now = DateTime.now();
      for (var i = 0; i < 65; i++) {
        await repository.createReminder(
          _reminder('r$i', at: now.add(Duration(minutes: i + 1))),
        );
      }
      await iosScheduler.synchronize();
      expect(notifications.pending, hasLength(64));
      final owners = notifications.pending.values
          .where((item) => item.id != 7)
          .map((item) => jsonDecode(item.payload!)['id'])
          .toSet();
      expect(owners, contains('r0'));
      expect(owners, contains('r62'));
      expect(owners, isNot(contains('r63')));
    },
  );
}
