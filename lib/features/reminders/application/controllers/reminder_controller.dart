import 'dart:async';

import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';

class ReminderController {
	ReminderController({required this.repository, this.synchronizeNotifications});

	final ReminderRepository repository;
	final Future<void> Function()? synchronizeNotifications;
	static const _log = AppLogger('ReminderController');

	Future<void> _synchronize() async {
		if (synchronizeNotifications == null) return;
		try {
			await synchronizeNotifications!();
		} catch (error, stack) {
			_log.error('Reminder saved but notification synchronization failed', error, stack);
		}
	}

	Future<List<Reminder>> loadReminders({
		DateTime? from,
		DateTime? to,
	}) async {
		return repository.getReminders(from: from, to: to);
	}

	Future<Reminder?> getReminderById(String reminderId) async {
		return repository.getReminderById(reminderId);
	}

	Future<List<Reminder>> getRemindersByRelatedItemId(String relatedItemId) async {
		return repository.getRemindersByRelatedItemId(relatedItemId);
	}

	Future<void> createReminder(Reminder reminder) async {
		await repository.createReminder(reminder);
		unawaited(_synchronize());
	}

	Future<void> updateReminder(Reminder reminder) async {
		await repository.updateReminder(reminder);
		unawaited(_synchronize());
	}

	Future<void> deleteReminder(String reminderId) async {
		await repository.deleteReminder(reminderId);
		unawaited(_synchronize());
	}

	Future<void> setReminderActive({
		required String reminderId,
		required bool isActive,
	}) async {
		await repository.setReminderActive(
			reminderId: reminderId,
			isActive: isActive,
		);
		unawaited(_synchronize());
	}
}
