import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/data/repositories/note_repository_impl.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/search/application/global_search_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

int _databaseCounter = 0;

String _memoryDatabasePath(String name) =>
    'file:${name}_${_databaseCounter++}?mode=memory&cache=shared';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'searches tasks, notes, and reminders using one trimmed query',
    () async {
      final taskDataSource = SQLiteTaskDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryDatabasePath('search_tasks'),
      );
      final noteDataSource = SQLiteNoteDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryDatabasePath('search_notes'),
      );
      final reminderDataSource = SQLiteReminderDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: _memoryDatabasePath('search_reminders'),
      );

      await taskDataSource.createTask(
        Task(
          id: 'task-1',
          title: 'Project timeline',
          createdAt: DateTime(2026, 6, 1),
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        ),
      );
      await noteDataSource.createNote(
        Note(
          id: 'note-1',
          title: 'Meeting',
          content: 'Project decisions',
          createdAt: DateTime(2026, 6, 2),
          isPinned: false,
          archived: true,
        ),
      );
      await reminderDataSource.createReminder(
        Reminder(
          id: 'reminder-1',
          title: 'Follow up',
          description: 'Project update',
          scheduledAt: DateTime(2026, 6, 3, 10),
          type: ReminderType.task,
          isActive: true,
          createdAt: DateTime(2026, 6, 2),
        ),
      );

      final controller = GlobalSearchController(
        tasks: TaskController(
          repository: TaskRepositoryImpl(dataSource: taskDataSource),
        ),
        notes: NoteController(
          repository: NoteRepositoryImpl(dataSource: noteDataSource),
        ),
        reminders: ReminderController(
          repository: ReminderRepositoryImpl(dataSource: reminderDataSource),
        ),
      );

      final results = await controller.search('  pRoJeCt  ');

      expect(results.tasks.map((task) => task.id), ['task-1']);
      expect(results.notes.map((note) => note.id), ['note-1']);
      expect(results.reminders.map((reminder) => reminder.id), ['reminder-1']);
    },
  );

  test('returns empty results without searching for a blank query', () async {
    final taskDataSource = SQLiteTaskDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: _memoryDatabasePath('blank_tasks'),
    );
    final noteDataSource = SQLiteNoteDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: _memoryDatabasePath('blank_notes'),
    );
    final reminderDataSource = SQLiteReminderDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: _memoryDatabasePath('blank_reminders'),
    );
    final controller = GlobalSearchController(
      tasks: TaskController(
        repository: TaskRepositoryImpl(dataSource: taskDataSource),
      ),
      notes: NoteController(
        repository: NoteRepositoryImpl(dataSource: noteDataSource),
      ),
      reminders: ReminderController(
        repository: ReminderRepositoryImpl(dataSource: reminderDataSource),
      ),
    );

    final results = await controller.search(' \t ');

    expect(results.isEmpty, isTrue);
    expect(results.tasks, isEmpty);
    expect(results.notes, isEmpty);
    expect(results.reminders, isEmpty);
  });
}
