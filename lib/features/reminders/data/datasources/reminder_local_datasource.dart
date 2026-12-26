import 'package:nuvora/features/reminders/domain/entities/reminder.dart';

typedef ReminderNotificationMappings = ({
  Map<String, int> reminders,
  Map<(String, int), int> occurrences,
});

abstract interface class ReminderNotificationMappingSource {
  Future<ReminderNotificationMappings> getNotificationMappings();
}

abstract class ReminderDataSource {
  Future<List<Reminder>> getRemindersForExport();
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
