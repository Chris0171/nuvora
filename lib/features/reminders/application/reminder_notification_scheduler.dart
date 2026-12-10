import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

class ReminderNotificationScheduler {
  ReminderNotificationScheduler({
    required this.repository,
    required this.dataSource,
    required this.notifications,
    required this.permissions,
    TargetPlatform? platform,
  }) : platform = platform ?? defaultTargetPlatform;

  final ReminderRepository repository;
  final SQLiteReminderDataSource dataSource;
  final NotificationService notifications;
  final PermissionService permissions;
  final TargetPlatform platform;
  final AppLogger _log = const AppLogger('ReminderNotifications');
  Future<void> _tail = Future.value();

  Future<void> synchronize({bool forceReschedule = false}) {
    final operation = _tail.then((_) => _reconcile(forceReschedule));
    _tail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        _log.error('Reminder reconciliation failed', error, stack);
      },
    );
    return operation;
  }

  Future<void> _reconcile(bool forceReschedule) async {
    final permission = await permissions.status();
    if (permission == NotificationPermissionStatus.unsupported) return;
    await notifications.initialize();

    final reminders = await repository.getReminders();
    final ids = await dataSource.getNotificationIds();
    final pending = await notifications.getPendingNotifications();
    final byId = {for (final item in pending) item.id: item};
    final owned = <int, String>{};
    for (final entry in ids.entries) {
      final item = byId[entry.value];
      if (item != null && _owner(item.payload) == entry.key) {
        owned[entry.value] = entry.key;
      }
    }
    final foreignIds = pending
        .where((item) => !owned.containsKey(item.id))
        .map((item) => item.id)
        .toSet();
    final now = DateTime.now();
    final eligible =
        reminders
            .where(
              (reminder) =>
                  reminder.isActive &&
                  reminder.deletedAt == null &&
                  reminder.scheduledAt.isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final capacity = platform == TargetPlatform.iOS
        ? (64 - foreignIds.length).clamp(0, 64)
        : eligible.length;
    final desired = permission == NotificationPermissionStatus.granted
        ? eligible.take(capacity).toList()
        : <Reminder>[];
    if (permission == NotificationPermissionStatus.granted &&
        desired.length < eligible.length) {
      _log.warning(
        'iOS notification limit reached; remaining reminders will sync on next launch or resume',
      );
    }
    final desiredById = {for (final reminder in desired) reminder.id: reminder};
    final failedCancellations = <int>{};
    for (final entry in owned.entries) {
      final reminder = desiredById[entry.value];
      final current = byId[entry.key]!;
      if (!forceReschedule && reminder != null && _matches(current, reminder)) {
        continue;
      }
      try {
        await notifications.cancelNotification(entry.key);
        byId.remove(entry.key);
      } catch (error, stack) {
        failedCancellations.add(entry.key);
        _log.error('Could not cancel reminder notification', error, stack);
      }
    }
    for (final reminder in desired) {
      try {
        final id = await dataSource.notificationIdFor(reminder.id, foreignIds);
        if (failedCancellations.contains(id)) continue;
        final current = byId[id];
        if (current != null && _matches(current, reminder)) continue;
        if (!reminder.scheduledAt.isAfter(DateTime.now())) continue;
        if (platform == TargetPlatform.iOS && byId.length >= 64) {
          _log.warning('No iOS notification slots are available', reminder.id);
          continue;
        }
        await notifications.scheduleNotification(
          id: id,
          title: reminder.title,
          body: reminder.description ?? '',
          scheduledDateTime: reminder.scheduledAt,
          payload: _payload(reminder),
        );
        byId[id] = PendingNotificationRequest(
          id,
          reminder.title,
          reminder.description ?? '',
          _payload(reminder),
        );
      } catch (error, stack) {
        _log.error('Could not schedule reminder notification', error, stack);
      }
    }
  }

  String _payload(Reminder reminder) => jsonEncode({
    'kind': 'nuvora.reminder',
    'id': reminder.id,
    'at': reminder.scheduledAt.millisecondsSinceEpoch,
  });

  String? _owner(String? payload) {
    if (payload == null) return null;
    try {
      final value = jsonDecode(payload);
      if (value is Map<String, dynamic> &&
          value['kind'] == 'nuvora.reminder' &&
          value['id'] is String) {
        return value['id'] as String;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  bool _matches(PendingNotificationRequest notification, Reminder reminder) =>
      notification.payload == _payload(reminder) &&
      notification.title == reminder.title &&
      notification.body == (reminder.description ?? '');
}
