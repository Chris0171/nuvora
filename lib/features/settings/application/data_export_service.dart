import 'dart:convert';

import 'package:nuvora/features/insights/data/datasources/analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/notes/data/datasources/note_local_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/data/datasources/reminder_local_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/tasks/data/datasources/category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

class UserDataExport {
  const UserDataExport({
    required this.fileName,
    required this.content,
    required this.exportedAt,
  });

  final String fileName;
  final String content;
  final DateTime exportedAt;
}

abstract interface class UserDataExportService {
  Future<UserDataExport> createExport();
}

class DataExportService implements UserDataExportService {
  DataExportService({
    required this.tasks,
    required this.categories,
    required this.notes,
    required this.reminders,
    required this.settings,
    required this.analytics,
    required Map<String, int> schemaVersions,
    DateTime Function()? clock,
    Future<String> Function()? appVersion,
    String Function()? backupId,
  }) : _schemaVersions = Map.unmodifiable(schemaVersions),
       _clock = clock ?? DateTime.now,
       _appVersion = appVersion ?? _installedAppVersion,
       _backupId = backupId ?? const Uuid().v4;

  static const formatVersion = 2;

  final TaskDataSource tasks;
  final CategoryDataSource categories;
  final NoteDataSource notes;
  final ReminderDataSource reminders;
  final SettingsLocalDataSource settings;
  final AnalyticsSnapshotDataSource analytics;
  final Map<String, int> _schemaVersions;
  final DateTime Function() _clock;
  final Future<String> Function() _appVersion;
  final String Function() _backupId;

  static Future<String> _installedAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty || info.buildNumber.isEmpty) {
      throw StateError('Installed app version is unavailable');
    }
    return '${info.version}+${info.buildNumber}';
  }

  @override
  Future<UserDataExport> createExport() async {
    final tasks = await this.tasks.getTasksForExport();
    final categories = await this.categories.getCategories();
    final notes = await this.notes.getNotesForExport();
    final reminders = await this.reminders.getRemindersForExport();
    final settings = await this.settings.getSettings();
    final snapshots = await analytics.getHistory();
    final Object mappingSource = this.reminders;
    if (mappingSource is! ReminderNotificationMappingSource) {
      throw StateError('Notification mappings are unavailable for export');
    }
    final mappings = await mappingSource.getNotificationMappings();
    final exportedAt = _clock().toUtc();
    final timestamp = exportedAt
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');

    final document = <String, Object?>{
      'format': 'nuvora-data-export',
      'formatVersion': formatVersion,
      'metadata': {
        'appVersion': await _appVersion(),
        'backupId': _backupId(),
        'exportedAt': exportedAt.toIso8601String(),
        'schemaVersions': _schemaVersions,
        'recordCounts': {
          'tasks': tasks.length,
          'categories': categories.length,
          'notes': notes.length,
          'reminders': reminders.length,
          'settings': 1,
          'analytics': snapshots.length,
        },
      },
      'data': {
        'tasks': tasks.map(_taskToJson).toList(growable: false),
        'categories': categories.map(_categoryToJson).toList(growable: false),
        'notes': notes.map(_noteToJson).toList(growable: false),
        'reminders': reminders.map(_reminderToJson).toList(growable: false),
        'settings': _settingsToJson(settings),
        'analytics': snapshots.map(_snapshotToJson).toList(growable: false),
        'notificationMappings': {
          'reminders': [
            for (final entry in mappings.reminders.entries)
              {'reminderId': entry.key, 'notificationId': entry.value},
          ],
          'occurrences': [
            for (final entry in mappings.occurrences.entries)
              {
                'reminderId': entry.key.$1,
                'occurrenceAtMillis': entry.key.$2,
                'notificationId': entry.value,
              },
          ],
        },
      },
    };
    final content = const JsonEncoder.withIndent('  ').convert(document);
    final validation = const BackupValidator().validate(content);
    if (validation.status != BackupStatus.validV2) {
      throw validation.error ?? StateError('Export validation failed');
    }

    return UserDataExport(
      fileName: 'nuvora-export-$timestamp.json',
      content: content,
      exportedAt: exportedAt,
    );
  }

  Map<String, Object?> _taskToJson(Task task) => {
    'id': task.id,
    'title': task.title,
    'description': task.description,
    'createdAt': _dateToJson(task.createdAt),
    'updatedAt': _dateToJson(task.updatedAt),
    'dueDate': _dateToJson(task.dueDate),
    'isCompleted': task.isCompleted,
    'priority': task.priority.name,
    'categoryId': task.categoryId,
    'repeatType': task.repeatType.name,
    'archived': task.archived,
    'deletedAt': _dateToJson(task.deletedAt),
  };

  Map<String, Object?> _categoryToJson(Category category) => {
    'id': category.id,
    'name': category.name,
  };

  Map<String, Object?> _noteToJson(Note note) => {
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'createdAt': _dateToJson(note.createdAt),
    'updatedAt': _dateToJson(note.updatedAt),
    'isPinned': note.isPinned,
    'archived': note.archived,
    'deletedAt': _dateToJson(note.deletedAt),
  };

  Map<String, Object?> _reminderToJson(Reminder reminder) => {
    'id': reminder.id,
    'title': reminder.title,
    'description': reminder.description,
    'scheduledAt': _dateToJson(reminder.scheduledAt),
    'timeZone': reminder.timeZone,
    'relatedItemId': reminder.relatedItemId,
    'type': reminder.type.name,
    'isActive': reminder.isActive,
    'createdAt': _dateToJson(reminder.createdAt),
    'updatedAt': _dateToJson(reminder.updatedAt),
    'archived': reminder.archived,
    'deletedAt': _dateToJson(reminder.deletedAt),
  };

  Map<String, Object?> _settingsToJson(UserSettings settings) => {
    'themePreference': settings.themePreference.name,
    'accentColor': settings.accentColor.name,
    'notificationsEnabled': settings.notificationsEnabled,
    'language': settings.language,
    'hasCompletedOnboarding': settings.hasCompletedOnboarding,
    'primaryGoal': settings.userGoal?.goal.name,
    'customGoal': settings.userGoal?.customDescription,
    'firstWeekStartDate': settings.firstWeekStartDate == null
        ? null
        : firstWeekDateKey(settings.firstWeekStartDate!),
    'dismissedFirstWeekSuggestions': settings.dismissedFirstWeekSuggestions,
    'onboardingStage': settings.onboardingStage.name,
    'onboardingWelcomePage': settings.onboardingWelcomePage,
    'onboardingTaskId': settings.onboardingTaskId,
    'onboardingReminderId': settings.onboardingReminderId,
  };

  Map<String, Object?> _snapshotToJson(InsightsSnapshot snapshot) => {
    'id': snapshot.id,
    'periodDate': snapshot.periodDate,
    'capturedAt': _dateToJson(snapshot.capturedAt),
    'metricsSchemaVersion': snapshot.metricsSchemaVersion,
    'totalTasks': snapshot.totalTasks,
    'completedTasks': snapshot.completedTasks,
    'pendingTasks': snapshot.pendingTasks,
    'completionRate': snapshot.completionRate,
    'productivityScore': snapshot.productivityScore,
    'completedThisWeek': snapshot.completedThisWeek,
    'createdNotesThisWeek': snapshot.createdNotesThisWeek,
    'weeklyProductivity': snapshot.weeklyProductivity,
    'totalNotes': snapshot.totalNotes,
    'totalReminders': snapshot.totalReminders,
    'activeReminders': snapshot.activeReminders,
    'inactiveReminders': snapshot.inactiveReminders,
  };

  String? _dateToJson(DateTime? value) => value?.toUtc().toIso8601String();
}
