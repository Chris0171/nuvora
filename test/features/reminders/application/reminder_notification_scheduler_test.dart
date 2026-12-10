import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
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
    if (failSchedule) throw StateError('schedule failed');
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
  setUpAll(sqfliteFfiInit);
  var sequence = 0;
  late SQLiteReminderDataSource dataSource;
  late ReminderRepositoryImpl repository;
  late _Notifications notifications;
  late _Permissions permissions;
  late ReminderNotificationScheduler scheduler;
  late ReminderController controller;
  Future<void>? lastSynchronization;

  Future<void> waitForMutationSync() async {
    final sync = lastSynchronization;
    lastSynchronization = null;
    expect(sync, isNotNull, reason: 'The controller must initiate synchronization');
    await sync!;
  }

  setUp(() {
    lastSynchronization = null;
    dataSource = SQLiteReminderDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: 'file:scheduling_${sequence++}?mode=memory&cache=shared',
    );
    repository = ReminderRepositoryImpl(dataSource: dataSource);
    notifications = _Notifications();
    permissions = _Permissions();
    scheduler = ReminderNotificationScheduler(
      repository: repository,
      dataSource: dataSource,
      notifications: notifications,
      permissions: permissions,
      platform: TargetPlatform.android,
    );
    controller = ReminderController(
      repository: repository,
      synchronizeNotifications: () => lastSynchronization = scheduler.synchronize(),
    );
  });

  test('creates, updates, deactivates, reactivates and deletes with a stable ID', () async {
    await controller.createReminder(_reminder('1234567890123456'));
    await waitForMutationSync();
    var reminder = (await repository.getReminders()).single;
    expect(reminder.id, isNot('1234567890123456'));
    final id = notifications.pending.keys.single;
    expect(notifications.pending[id]!.title, reminder.title);
    expect(notifications.pending[id]!.body, reminder.description);
    expect(notifications.scheduledTimes[id], reminder.scheduledAt);
    expect(jsonDecode(notifications.pending[id]!.payload!)['id'], reminder.id);

    reminder = reminder.copyWith(
      scheduledAt: reminder.scheduledAt.add(const Duration(hours: 2)),
    );
    await controller.updateReminder(reminder);
    await waitForMutationSync();
    expect(notifications.canceled, [id]);
    expect(notifications.pending.keys, [id]);
    expect(notifications.scheduledTimes[id], reminder.scheduledAt);
    expect(jsonDecode(notifications.pending[id]!.payload!)['at'],
        reminder.scheduledAt.millisecondsSinceEpoch);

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

    await controller.setReminderActive(reminderId: reminder.id, isActive: false);
    await waitForMutationSync();
    expect(notifications.pending, isEmpty);
    await controller.setReminderActive(reminderId: reminder.id, isActive: true);
    await waitForMutationSync();
    expect(notifications.pending.keys, [id]);
    await controller.deleteReminder(reminder.id);
    await waitForMutationSync();
    expect(notifications.pending, isEmpty);
  });

  test('does not schedule past or inactive reminders, but schedules on activation', () async {
    await controller.createReminder(_reminder('past', at: DateTime.now().subtract(const Duration(minutes: 1))));
    await waitForMutationSync();
    await controller.createReminder(_reminder('inactive', active: false));
    await waitForMutationSync();
    expect(notifications.pending, isEmpty);
    await controller.setReminderActive(reminderId: 'inactive', isActive: true);
    await waitForMutationSync();
    expect(notifications.pending, hasLength(1));
  });

  test('moving a reminder to the past cancels only its notification', () async {
    await controller.createReminder(_reminder('changed'));
    await waitForMutationSync();
    final changedId = notifications.pending.keys.single;
    await controller.createReminder(_reminder('other'));
    await waitForMutationSync();
    final otherId = notifications.pending.keys.singleWhere((id) => id != changedId);

    final reminder = (await repository.getReminderById('changed'))!;
    await controller.updateReminder(
      reminder.copyWith(scheduledAt: DateTime.now().subtract(const Duration(minutes: 1))),
    );
    await waitForMutationSync();

    expect(notifications.pending.keys, [otherId]);
    expect(notifications.canceled, [changedId]);
  });

  test('reconciles persisted reminders and avoids duplicating unchanged notifications', () async {
    await repository.createReminder(_reminder('existing'));
    await Future.wait([scheduler.synchronize(), scheduler.synchronize(), scheduler.synchronize()]);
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
  });

  test('preserves unrelated notifications even on ID collision', () async {
    notifications.pending[1000000000] =
        const PendingNotificationRequest(1000000000, 'Other', 'Other', 'other');
    await controller.createReminder(_reminder('one'));
    await scheduler.synchronize();
    expect(notifications.pending.keys, containsAll([1000000000, 1000000001]));
    await controller.deleteReminder('one');
    await scheduler.synchronize();
    expect(notifications.pending.keys, [1000000000]);
    expect(notifications.canceled, isNot(contains(1000000000)));
  });

  test('reassigns an existing ID if another notification has occupied it', () async {
    await controller.createReminder(_reminder('one'));
    await scheduler.synchronize();
    final oldId = notifications.pending.keys.single;
    notifications.pending[oldId] =
        PendingNotificationRequest(oldId, 'Other', 'Other', 'foreign');
    await scheduler.synchronize();
    expect(notifications.pending[oldId]!.payload, 'foreign');
    expect(notifications.pending, hasLength(2));
    expect((await dataSource.getNotificationIds())['one'], isNot(oldId));
    expect(notifications.canceled, isNot(contains(oldId)));
  });

  test('forced reconciliation replaces cached alarms after platform changes', () async {
    await controller.createReminder(_reminder('one'));
    await scheduler.synchronize();
    final id = notifications.pending.keys.single;
    await scheduler.synchronize(forceReschedule: true);
    expect(notifications.canceled, [id]);
    expect(notifications.scheduled, [id, id]);
    expect(notifications.pending.keys, [id]);
  });

  test('keeps CRUD working without permission and syncs when granted again', () async {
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
  });

  test('preserves saved changes and retries after notification failures', () async {
    notifications.failSchedule = true;
    await controller.createReminder(_reminder('failure'));
    await scheduler.synchronize();
    expect(await repository.getReminderById('failure'), isNotNull);
    expect(notifications.pending, isEmpty);
    notifications.failSchedule = false;
    await scheduler.synchronize();
    final id = notifications.pending.keys.single;
    notifications.failCancel = true;
    final updated = (await repository.getReminderById('failure'))!.copyWith(title: 'New title');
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
  });

  test('on iOS schedules the earliest reminders within remaining system capacity', () async {
    final iosScheduler = ReminderNotificationScheduler(
      repository: repository,
      dataSource: dataSource,
      notifications: notifications,
      permissions: permissions,
      platform: TargetPlatform.iOS,
    );
    notifications.pending[7] = const PendingNotificationRequest(7, 'Other', '', 'other');
    final now = DateTime.now();
    for (var i = 0; i < 65; i++) {
      await repository.createReminder(_reminder('r$i', at: now.add(Duration(minutes: i + 1))));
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
  });
}
