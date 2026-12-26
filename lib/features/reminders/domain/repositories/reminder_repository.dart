import 'package:nuvora/features/reminders/domain/entities/reminder.dart';

abstract class ReminderRepository {
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to});
  Future<List<Reminder>> searchReminders(String query);

  Future<Reminder?> getReminderById(String reminderId);
  Future<List<Reminder>> getRemindersByRelatedItemId(String relatedItemId);
  Future<void> createReminder(Reminder reminder, {int? expectedDataGeneration});
  Future<void> updateReminder(Reminder reminder);
  Future<void> deleteReminder(String reminderId, {int dataGeneration = 0});
  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
    int dataGeneration = 0,
  });
}
