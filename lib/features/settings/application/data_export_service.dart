import 'dart:convert';

import 'package:nuvora/features/notes/data/datasources/note_local_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/data/datasources/reminder_local_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/data/datasources/category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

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
    required Map<String, int> schemaVersions,
    DateTime Function()? clock,
  }) : _schemaVersions = Map.unmodifiable(schemaVersions),
       _clock = clock ?? DateTime.now;

  static const formatVersion = 1;
  static const appVersion = '1.0.0+1';

  final TaskDataSource tasks;
  final CategoryDataSource categories;
  final NoteDataSource notes;
  final ReminderDataSource reminders;
  final SettingsLocalDataSource settings;
  final Map<String, int> _schemaVersions;
  final DateTime Function() _clock;

  @override
  Future<UserDataExport> createExport() async {
    final tasks = await this.tasks.getTasksForExport();
    final categories = await this.categories.getCategories();
    final notes = await this.notes.getNotesForExport();
    final reminders = await this.reminders.getRemindersForExport();
    final settings = await this.settings.getSettings();
    final exportedAt = _clock().toUtc();
    final timestamp = exportedAt
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');

    final document = <String, Object?>{
      'format': 'nuvora-data-export',
      'formatVersion': formatVersion,
      'metadata': {
        'appVersion': appVersion,
        'exportedAt': exportedAt.toIso8601String(),
        'schemaVersions': _schemaVersions,
      },
      'data': {
        'tasks': tasks.map(_taskToJson).toList(growable: false),
        'categories': categories.map(_categoryToJson).toList(growable: false),
        'notes': notes.map(_noteToJson).toList(growable: false),
        'reminders': reminders.map(_reminderToJson).toList(growable: false),
        'settings': _settingsToJson(settings),
      },
    };

    return UserDataExport(
      fileName: 'nuvora-export-$timestamp.json',
      content: const JsonEncoder.withIndent('  ').convert(document),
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
  };

  String? _dateToJson(DateTime? value) => value?.toUtc().toIso8601String();
}
