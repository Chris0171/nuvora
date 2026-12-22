import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _databaseSequence = 0;

String _memoryPath(String name) =>
    'file:export_${name}_${_databaseSequence++}?mode=memory&cache=shared';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'exports all user data and preserves fields without mutating databases',
    () async {
      final tasks = SQLiteTaskDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryPath('tasks'),
      );
      final categories = SQLiteCategoryDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryPath('categories'),
      );
      final notes = SQLiteNoteDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryPath('notes'),
      );
      final reminders = SQLiteReminderDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryPath('reminders'),
      );
      final settings = SQLiteSettingsLocalDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryPath('settings'),
      );
      addTearDown(() async {
        await (await tasks.db).close();
        await (await categories.db).close();
        await (await notes.db).close();
        await (await reminders.db).close();
        await (await settings.db).close();
      });

      final createdAt = DateTime.utc(2025, 4, 3, 10, 11, 12);
      final updatedAt = DateTime.utc(2025, 4, 4, 11, 12, 13);
      final dueDate = DateTime.utc(2025, 5, 1, 8);
      final deletedAt = DateTime.utc(2025, 5, 2, 9);
      await categories.createCategory(
        const Category(id: 'category-1', name: 'Work'),
      );
      await tasks.createTask(
        Task(
          id: 'task-1',
          title: 'Archived task',
          description: 'Preserve every task field',
          createdAt: createdAt,
          updatedAt: updatedAt,
          dueDate: dueDate,
          isCompleted: true,
          priority: Priority.high,
          categoryId: 'category-1',
          repeatType: RepeatType.weekly,
          archived: true,
          deletedAt: deletedAt,
        ),
      );
      await notes.createNote(
        Note(
          id: 'note-1',
          title: 'Archived note',
          content: 'Preserve note content',
          createdAt: createdAt,
          updatedAt: updatedAt,
          isPinned: true,
          archived: true,
          deletedAt: deletedAt,
        ),
      );
      await reminders.createReminder(
        Reminder(
          id: 'reminder-1',
          title: 'Related reminder',
          description: 'Preserve recurrence link',
          scheduledAt: dueDate,
          timeZone: 'America/New_York',
          relatedItemId: 'task-1',
          type: ReminderType.task,
          isActive: false,
          createdAt: createdAt,
          updatedAt: updatedAt,
          archived: true,
          deletedAt: deletedAt,
        ),
      );
      await settings.saveSettings(
        UserSettings(
          themePreference: ThemePreference.dark,
          accentColor: AccentColorPreference.teal,
          notificationsEnabled: false,
          language: 'es',
          hasCompletedOnboarding: true,
          firstWeekStartDate: DateTime(2025, 6, 6),
          dismissedFirstWeekSuggestions: 3,
          userGoal: UserGoalSelection(
            goal: UserGoal.other,
            customDescription: 'Plan projects',
          ),
        ),
      );

      final export = await DataExportService(
        tasks: tasks,
        categories: categories,
        notes: notes,
        reminders: reminders,
        settings: settings,
        schemaVersions: {
          'tasks': tasks.databaseVersion,
          'categories': categories.databaseVersion,
          'notes': notes.databaseVersion,
          'reminders': reminders.databaseVersion,
          'settings': settings.databaseVersion,
        },
        clock: () => DateTime.utc(2025, 6, 7, 8, 9, 10),
      ).createExport();
      final document = jsonDecode(export.content) as Map<String, dynamic>;
      final data = document['data'] as Map<String, dynamic>;

      expect(document['format'], 'nuvora-data-export');
      expect(document['formatVersion'], DataExportService.formatVersion);
      expect(document['metadata']['appVersion'], DataExportService.appVersion);
      expect(document['metadata']['exportedAt'], '2025-06-07T08:09:10.000Z');
      expect(document['metadata']['schemaVersions'], {
        'tasks': 3,
        'categories': 1,
        'notes': 2,
        'reminders': 4,
        'settings': 8,
      });
      expect(export.fileName, 'nuvora-export-2025-06-07T08-09-10-000Z.json');
      expect(data['categories'], [
        {'id': 'category-1', 'name': 'Work'},
      ]);

      final task = (data['tasks'] as List).single as Map<String, dynamic>;
      expect(task['id'], 'task-1');
      expect(task['createdAt'], createdAt.toIso8601String());
      expect(task['updatedAt'], updatedAt.toIso8601String());
      expect(task['dueDate'], dueDate.toIso8601String());
      expect(task['categoryId'], 'category-1');
      expect(task['priority'], 'high');
      expect(task['repeatType'], 'weekly');
      expect(task['archived'], isTrue);
      expect(task['deletedAt'], deletedAt.toIso8601String());

      final note = (data['notes'] as List).single as Map<String, dynamic>;
      expect(note['content'], 'Preserve note content');
      expect(note['isPinned'], isTrue);
      expect(note['archived'], isTrue);
      expect(note['deletedAt'], deletedAt.toIso8601String());

      final reminder =
          (data['reminders'] as List).single as Map<String, dynamic>;
      expect(reminder['timeZone'], 'America/New_York');
      expect(reminder['relatedItemId'], 'task-1');
      expect(reminder['type'], 'task');
      expect(reminder['isActive'], isFalse);
      expect(reminder['deletedAt'], deletedAt.toIso8601String());
      expect(data['settings'], {
        'themePreference': 'dark',
        'accentColor': 'teal',
        'hasCompletedOnboarding': true,
        'primaryGoal': 'other',
        'customGoal': 'Plan projects',
        'firstWeekStartDate': '2025-06-06',
        'dismissedFirstWeekSuggestions': 3,
        'notificationsEnabled': false,
        'language': 'es',
      });
      expect(export.content, isNot(contains('notification_id')));

      expect(await tasks.getTasks(), isEmpty);
      expect(await notes.getNotes(), isEmpty);
      expect(await reminders.getReminders(), isEmpty);
      expect(await tasks.getTasksForExport(), hasLength(1));
      expect(await notes.getNotesForExport(), hasLength(1));
      expect(await reminders.getRemindersForExport(), hasLength(1));
    },
  );
}
