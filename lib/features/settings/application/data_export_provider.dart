import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:nuvora/features/settings/application/data_export_share_service.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

final dataExportServiceProvider = Provider<UserDataExportService>((ref) {
  final tasks = ref.read(taskDataSourceProvider);
  final categories = ref.read(categoryDataSourceProvider);
  final notes = ref.read(noteDataSourceProvider);
  final reminders = ref.read(reminderDataSourceProvider);
  final settings = ref.read(settingsLocalDataSourceProvider);
  final analytics = ref.read(analyticsSnapshotDataSourceProvider);

  return DataExportService(
    tasks: tasks,
    categories: categories,
    notes: notes,
    reminders: reminders,
    settings: settings,
    analytics: analytics,
    schemaVersions: {
      'tasks': _schemaVersion(tasks),
      'categories': _schemaVersion(categories),
      'notes': _schemaVersion(notes),
      'reminders': _schemaVersion(reminders),
      'settings': _schemaVersion(settings),
      'analytics': _schemaVersion(analytics),
    },
  );
});

final dataExportShareServiceProvider = Provider<DataExportShareService>(
  (ref) => SharePlusDataExportShareService(),
);

int _schemaVersion(Object dataSource) {
  if (dataSource is SqliteDatasourceBase) return dataSource.databaseVersion;
  throw StateError('Data export requires SQLite data sources.');
}
