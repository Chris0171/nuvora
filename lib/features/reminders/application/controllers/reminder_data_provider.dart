import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';

final reminderDataSourceProvider = Provider<SQLiteReminderDataSource>((ref) {
  return SQLiteReminderDataSource();
});

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepositoryImpl(
    dataSource: ref.read(reminderDataSourceProvider),
  );
});
