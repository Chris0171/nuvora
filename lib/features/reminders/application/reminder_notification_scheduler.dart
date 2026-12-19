import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/notes/domain/repositories/note_repository.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/tasks/domain/services/task_recurrence_calculator.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';
import 'package:timezone/timezone.dart' as tz;

typedef _OccurrenceKey = (String, int?);

class _Occurrence {
  const _Occurrence(this.reminder, this.at, this.recurring);
  final Reminder reminder;
  final DateTime at;
  final bool recurring;

  _OccurrenceKey get key =>
      (reminder.id, recurring ? at.millisecondsSinceEpoch : null);
}

class ReminderNotificationScheduler {
  ReminderNotificationScheduler({
    required this.repository,
    required this.dataSource,
    required this.notifications,
    required this.permissions,
    this.tasks,
    this.notes,
    this.isNotificationsEnabled,
    TargetPlatform? platform,
    DateTime Function()? clock,
  }) : platform = platform ?? defaultTargetPlatform,
       _clock = clock ?? DateTime.now;

  final ReminderRepository repository;
  final SQLiteReminderDataSource dataSource;
  final NotificationService notifications;
  final PermissionService permissions;
  final TaskRepository? tasks;
  final NoteRepository? notes;
  final Future<bool> Function()? isNotificationsEnabled;
  final TargetPlatform platform;
  final DateTime Function() _clock;
  final AppLogger _log = const AppLogger('ReminderNotifications');
  Future<void> _tail = Future.value();

  Future<void> synchronize({bool forceReschedule = false}) {
    return _enqueue(forceReschedule, reportFailures: false);
  }

  Future<void> synchronizeReportingFailures() =>
      _enqueue(false, reportFailures: true);

  Future<void> _enqueue(bool forceReschedule, {required bool reportFailures}) {
    final operation = _tail.then(
      (_) => _reconcile(forceReschedule, reportFailures: reportFailures),
    );
    _tail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        _log.error('Reminder reconciliation failed', error, stack);
      },
    );
    return operation;
  }

  Future<void> _reconcile(
    bool forceReschedule, {
    required bool reportFailures,
  }) async {
    if (kIsWeb ||
        (platform != TargetPlatform.android && platform != TargetPlatform.iOS)) {
      return;
    }
    final enabled = await isNotificationsEnabled?.call() ?? true;
    final permission = enabled ? await permissions.status() : null;
    if (permission == NotificationPermissionStatus.unsupported) return;
    await notifications.initialize();

    final reminders = await repository.getReminders();
    final legacyIds = await dataSource.getNotificationIds();
    final occurrenceIds = await dataSource.getOccurrenceNotificationIds();
    final pending = await notifications.getPendingNotifications();
    final byId = {for (final item in pending) item.id: item};
    final owned = <int, _OccurrenceKey>{};
    for (final entry in legacyIds.entries) {
      if (_owner(byId[entry.value]?.payload) == entry.key) {
        owned[entry.value] = (entry.key, null);
      }
    }
    for (final entry in occurrenceIds.entries) {
      final item = byId[entry.value];
      if (_owner(item?.payload) == entry.key.$1 &&
          _occurrenceTime(item?.payload) == entry.key.$2) {
        owned[entry.value] = entry.key;
      }
    }
    final foreignIds = pending
        .where((item) => !owned.containsKey(item.id))
        .map((item) => item.id)
        .toSet();
    final limit = platform == TargetPlatform.iOS ? 64 : 500;
    final capacity = (limit - foreignIds.length).clamp(0, limit);
    final now = _clock();
    final desired = <_Occurrence>[];
    final failedOwners = <String>{};
    if (enabled &&
        permission == NotificationPermissionStatus.granted &&
        capacity > 0) {
      final needsTasks = reminders.any((r) => r.relatedItemId != null);
      if (needsTasks && tasks == null) {
        throw StateError('Task repository is required for linked reminders');
      }
      final taskList = needsTasks ? await tasks!.getTasks() : null;
      final tasksById = {for (final task in taskList ?? []) task.id: task};
      final needsNotes = reminders.any(
        (r) => r.relatedItemId != null && !tasksById.containsKey(r.relatedItemId),
      );
      if (needsNotes && notes == null) {
        throw StateError('Note repository is required for unresolved links');
      }
      final noteList = needsNotes ? await notes!.getNotes() : null;
      final noteIds = {for (final note in noteList ?? []) note.id};
      for (final reminder in reminders) {
        if (!reminder.isActive ||
            reminder.archived ||
            reminder.deletedAt != null) {
          continue;
        }
        var repeat = RepeatType.none;
        if (reminder.relatedItemId != null) {
          final task = tasksById[reminder.relatedItemId];
          if (task != null) {
            repeat = task.repeatType;
          } else if (!noteIds.contains(reminder.relatedItemId)) {
            continue;
          }
        }
        if (repeat == RepeatType.none) {
          if (reminder.scheduledAt.isAfter(now)) {
            desired.add(_Occurrence(reminder, reminder.scheduledAt, false));
          }
          continue;
        }
        try {
          var zoneName = reminder.timeZone;
          if (zoneName == null) {
            zoneName = await notifications.currentTimeZone();
            if (zoneName == null) {
              throw StateError('Cannot determine reminder time zone');
            }
          }
          final location = NotificationService.resolveTimeZone(zoneName);
          if (reminder.timeZone == null) {
            await dataSource.setTimeZoneIfMissing(reminder.id, zoneName);
          }
          desired.addAll(
            _nextOccurrences(reminder, repeat, location, now, capacity),
          );
        } catch (error, stack) {
          failedOwners.add(reminder.id);
          _log.error('Could not calculate reminder occurrences', error, stack);
        }
      }
    }
    desired.sort((a, b) {
      final date = a.at.compareTo(b.at);
      return date != 0 ? date : a.reminder.id.compareTo(b.reminder.id);
    });
    final selected = desired.take(capacity).toList();
    if (selected.length < desired.length) {
      _log.warning(
        'Notification capacity reached; remaining occurrences need a later sync',
      );
    }
    final desiredByKey = {
      for (final occurrence in selected) occurrence.key: occurrence,
    };
    for (final entry in owned.entries) {
      final occurrence = desiredByKey[entry.value];
      final current = byId[entry.key]!;
      if (!forceReschedule &&
          occurrence != null &&
          _matches(current, occurrence)) {
        continue;
      }
      try {
        await notifications.cancelNotification(entry.key);
        byId.remove(entry.key);
      } catch (error, stack) {
        failedOwners.add(entry.value.$1);
        _log.error('Could not cancel reminder notification', error, stack);
      }
    }
    final newlyScheduled = <String, List<int>>{};
    for (final occurrence in selected) {
      final reminder = occurrence.reminder;
      if (failedOwners.contains(reminder.id)) continue;
      try {
        final id = occurrence.recurring
            ? await dataSource.occurrenceNotificationIdFor(
                reminder.id,
                occurrence.at.millisecondsSinceEpoch,
                foreignIds,
              )
            : await dataSource.notificationIdFor(reminder.id, foreignIds);
        final current = byId[id];
        if (current != null && _matches(current, occurrence)) continue;
        if (!occurrence.at.isAfter(_clock())) continue;
        if (byId.length >= limit) {
          _log.warning('No notification slots are available', reminder.id);
          continue;
        }
        await notifications.scheduleNotification(
          id: id,
          title: reminder.title,
          body: reminder.description ?? '',
          scheduledDateTime: occurrence.at,
          payload: _payload(occurrence),
        );
        byId[id] = PendingNotificationRequest(
          id,
          reminder.title,
          reminder.description ?? '',
          _payload(occurrence),
        );
        newlyScheduled.putIfAbsent(reminder.id, () => []).add(id);
      } catch (error, stack) {
        failedOwners.add(reminder.id);
        _log.error('Could not schedule reminder notification', error, stack);
        for (final id in newlyScheduled[reminder.id] ?? <int>[]) {
          try {
            await notifications.cancelNotification(id);
            byId.remove(id);
          } catch (cleanupError, cleanupStack) {
            _log.error(
              'Could not roll back reminder notification',
              cleanupError,
              cleanupStack,
            );
          }
        }
      }
    }
    if ((!enabled || reportFailures) && failedOwners.isNotEmpty) {
      throw StateError(
        'Could not synchronize notifications for ${failedOwners.length} reminders',
      );
    }
  }

  List<_Occurrence> _nextOccurrences(
    Reminder reminder,
    RepeatType repeat,
    tz.Location location,
    DateTime now,
    int capacity,
  ) {
    final start = tz.TZDateTime.from(reminder.scheduledAt, location);
    var date = DateTime.utc(start.year, start.month, start.day);
    final today = tz.TZDateTime.from(now, location);
    if (repeat == RepeatType.daily || repeat == RepeatType.weekly) {
      final days = DateTime.utc(
        today.year,
        today.month,
        today.day,
      ).difference(date).inDays;
      final step = repeat == RepeatType.daily ? 1 : 7;
      if (days > step) {
        date = date.add(Duration(days: (days ~/ step - 1) * step));
      }
    }
    final result = <_Occurrence>[];
    final lastTransitionYear = location.transitionAt.isEmpty
        ? null
        : DateTime.fromMillisecondsSinceEpoch(location.transitionAt.last, isUtc: true).year;
    while (result.length < capacity) {
      final isStart =
          date.year == start.year &&
          date.month == start.month &&
          date.day == start.day;
      if (lastTransitionYear == 2037 && date.year >= 2038) {
        if (isStart && reminder.scheduledAt.isAfter(now)) {
          result.add(_Occurrence(reminder, reminder.scheduledAt, true));
        }
        _log.warning('Time zone transition data ends in 2037', reminder.id);
        break;
      }
      final at = isStart
          ? reminder.scheduledAt
          : _resolveLocalTime(location, date, start);
      if (at.isAfter(now)) result.add(_Occurrence(reminder, at, true));
      final next = TaskRecurrenceCalculator.nextOccurrence(
        repeatType: repeat,
        fromDate: date,
        useUtcCalendar: true,
      );
      if (next == null || !next.isAfter(date)) {
        throw StateError('Recurrence did not advance');
      }
      date = next;
    }
    return result;
  }

  DateTime _resolveLocalTime(
    tz.Location location,
    DateTime date,
    tz.TZDateTime start,
  ) {
    final wall = DateTime.utc(
      date.year,
      date.month,
      date.day,
      start.hour,
      start.minute,
      start.second,
      start.millisecond,
      start.microsecond,
    );
    final wallMs = wall.millisecondsSinceEpoch;
    final matches = <int>[];
    for (final offset in location.zones.map((zone) => zone.offset).toSet()) {
      final instant = wallMs - offset;
      if (location.timeZone(instant).offset == offset) matches.add(instant);
    }
    if (matches.isNotEmpty) {
      matches.sort();
      return DateTime.fromMillisecondsSinceEpoch(
        matches.first,
        isUtc: true,
      ).add(Duration(microseconds: wall.microsecond));
    }
    for (final transition in location.transitionAt) {
      final before = location.timeZone(transition - 1).offset;
      final after = location.timeZone(transition).offset;
      if (after > before &&
          wallMs >= transition + before &&
          wallMs < transition + after) {
        return DateTime.fromMillisecondsSinceEpoch(transition, isUtc: true);
      }
    }
    throw StateError(
      'Could not resolve local reminder time in ${location.name}',
    );
  }

  String _payload(_Occurrence occurrence) => jsonEncode({
    'kind': 'nuvora.reminder',
    'id': occurrence.reminder.id,
    'at': occurrence.at.millisecondsSinceEpoch,
  });

  Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null) return null;
    try {
      final value = jsonDecode(payload);
      if (value is Map<String, dynamic> &&
          value['kind'] == 'nuvora.reminder' &&
          value['id'] is String) {
        return value;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  String? _owner(String? payload) => _decodePayload(payload)?['id'] as String?;
  int? _occurrenceTime(String? payload) {
    final value = _decodePayload(payload)?['at'];
    return value is int ? value : null;
  }

  bool _matches(
    PendingNotificationRequest notification,
    _Occurrence occurrence,
  ) =>
      notification.payload == _payload(occurrence) &&
      notification.title == occurrence.reminder.title &&
      notification.body == (occurrence.reminder.description ?? '');
}
