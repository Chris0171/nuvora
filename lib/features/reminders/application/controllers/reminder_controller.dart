import 'dart:async';

import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';

class ReminderController {
  ReminderController({
    required this.repository,
    this.synchronizeNotifications,
    this.currentTimeZone,
  });

  final ReminderRepository repository;
  final Future<void> Function()? synchronizeNotifications;
  final Future<String?> Function()? currentTimeZone;
  static const _log = AppLogger('ReminderController');

  Future<Reminder> _withCurrentTimeZone(Reminder reminder) async {
    if (currentTimeZone == null) return reminder;
    try {
      final zone = await currentTimeZone!().timeout(const Duration(seconds: 2));
      return zone == null
          ? reminder.copyWith(clearTimeZone: true)
          : reminder.copyWith(timeZone: zone);
    } catch (error, stack) {
      _log.error('Could not determine reminder time zone', error, stack);
      return reminder.copyWith(clearTimeZone: true);
    }
  }

  Future<void> _synchronize() async {
    if (synchronizeNotifications == null) return;
    try {
      await synchronizeNotifications!();
    } catch (error, stack) {
      _log.error(
        'Reminder saved but notification synchronization failed',
        error,
        stack,
      );
    }
  }

  Future<List<Reminder>> loadReminders({DateTime? from, DateTime? to}) async {
    return repository.getReminders(from: from, to: to);
  }

  Future<List<Reminder>> searchReminders(String query) async {
    return repository.searchReminders(query);
  }

  Future<Reminder?> getReminderById(String reminderId) async {
    return repository.getReminderById(reminderId);
  }

  Future<List<Reminder>> getRemindersByRelatedItemId(
    String relatedItemId,
  ) async {
    return repository.getRemindersByRelatedItemId(relatedItemId);
  }

  Future<void> createReminder(
    Reminder reminder, {
    int? expectedDataGeneration,
  }) async {
    await repository.createReminder(
      await _withCurrentTimeZone(reminder),
      expectedDataGeneration: expectedDataGeneration,
    );
    unawaited(_synchronize());
  }

  Future<void> updateReminder(Reminder reminder) async {
    await repository.updateReminder(await _withCurrentTimeZone(reminder));
    unawaited(_synchronize());
  }

  Future<void> deleteReminder(
    String reminderId, {
    int dataGeneration = 0,
  }) async {
    await repository.deleteReminder(reminderId, dataGeneration: dataGeneration);
    unawaited(_synchronize());
  }

  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
    int dataGeneration = 0,
  }) async {
    await repository.setReminderActive(
      reminderId: reminderId,
      isActive: isActive,
      dataGeneration: dataGeneration,
    );
    unawaited(_synchronize());
  }
}
