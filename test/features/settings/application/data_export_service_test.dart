import 'dart:convert';
import 'dart:io';

import '../../../support/sqlite_test_access.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _databaseSequence = 0;

String _memoryPath(String name) =>
    'file:export_${name}_${_databaseSequence++}?mode=memory&cache=shared';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'exports all user data and preserves fields without mutating databases',
    () async {
      final tasks = SQLiteTaskDataSource(databasePath: _memoryPath('tasks'));
      final categories = SQLiteCategoryDataSource(
        databasePath: _memoryPath('categories'),
      );
      final notes = SQLiteNoteDataSource(databasePath: _memoryPath('notes'));
      final reminders = SQLiteReminderDataSource(
        databasePath: _memoryPath('reminders'),
      );
      final settings = SQLiteSettingsLocalDataSource(
        databasePath: _memoryPath('settings'),
      );
      final analytics = SQLiteAnalyticsSnapshotDataSource(
        databasePath: _memoryPath('analytics'),
      );
      addTearDown(() async {
        await (await tasks.db).close();
        await (await categories.db).close();
        await (await notes.db).close();
        await (await reminders.db).close();
        await (await settings.db).close();
        await (await analytics.db).close();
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
      await reminders.createReminder(
        Reminder(
          id: 'reminder-note-link',
          title: 'Task type linked to a note',
          scheduledAt: dueDate,
          relatedItemId: 'note-1',
          type: ReminderType.task,
          isActive: true,
          createdAt: createdAt,
          updatedAt: updatedAt,
          archived: true,
        ),
      );
      final notificationId = await reminders.notificationIdFor(
        'reminder-1',
        {},
      );
      final occurrenceId = await reminders.occurrenceNotificationIdFor(
        'reminder-1',
        dueDate.millisecondsSinceEpoch,
        {},
      );
      await reminders.createReminder(
        Reminder(
          id: 'reminder-task-link',
          title: 'Note type linked to a task',
          scheduledAt: dueDate,
          relatedItemId: 'task-1',
          type: ReminderType.note,
          isActive: false,
          createdAt: createdAt,
          updatedAt: updatedAt,
          archived: true,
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
          onboardingStage: OnboardingStage.taskReview,
          onboardingWelcomePage: 2,
          onboardingTaskId: 'task-1',
          onboardingReminderId: 'reminder-1',
        ),
      );
      await analytics.insertIfAbsent(
        InsightsSnapshot(
          id: '2025-06-06',
          periodDate: '2025-06-06',
          capturedAt: createdAt,
          metricsSchemaVersion: 2,
          totalTasks: 3,
          completedTasks: 1,
          pendingTasks: 2,
          completionRate: 1 / 3,
          productivityScore: 33,
          completedThisWeek: 1,
          createdNotesThisWeek: 2,
          weeklyProductivity: 20,
          totalNotes: 2,
          totalReminders: 2,
          activeReminders: 1,
          inactiveReminders: 1,
        ),
      );

      PackageInfo.setMockInitialValues(
        appName: 'Nuvora',
        packageName: 'test.nuvora',
        version: '2.3.4',
        buildNumber: '5',
        buildSignature: '',
      );
      final export = await DataExportService(
        tasks: tasks,
        categories: categories,
        notes: notes,
        reminders: reminders,
        settings: settings,
        analytics: analytics,
        schemaVersions: {
          'tasks': tasks.databaseVersion,
          'categories': categories.databaseVersion,
          'notes': notes.databaseVersion,
          'reminders': reminders.databaseVersion,
          'settings': settings.databaseVersion,
          'analytics': analytics.databaseVersion,
        },
        clock: () => DateTime.utc(2025, 6, 7, 8, 9, 10),
        backupId: () => 'backup-1',
      ).createExport();
      final document = jsonDecode(export.content) as Map<String, dynamic>;
      final data = document['data'] as Map<String, dynamic>;

      expect(document['format'], 'nuvora-data-export');
      expect(document['formatVersion'], DataExportService.formatVersion);
      expect(document['metadata']['appVersion'], '2.3.4+5');
      expect(document['metadata']['backupId'], 'backup-1');
      expect(document['metadata']['exportedAt'], '2025-06-07T08:09:10.000Z');
      expect(document['metadata']['schemaVersions'], {
        'tasks': 3,
        'categories': 1,
        'notes': 2,
        'reminders': 4,
        'settings': 8,
        'analytics': 1,
      });
      expect(document['metadata']['recordCounts'], {
        'tasks': 1,
        'categories': 1,
        'notes': 1,
        'reminders': 3,
        'settings': 1,
        'analytics': 1,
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
          (data['reminders'] as List).firstWhere(
                (item) => item['id'] == 'reminder-1',
              )
              as Map<String, dynamic>;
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
        'onboardingStage': 'taskReview',
        'onboardingWelcomePage': 2,
        'onboardingTaskId': 'task-1',
        'onboardingReminderId': 'reminder-1',
      });
      final snapshot = (data['analytics'] as List).single;
      expect(snapshot['id'], '2025-06-06');
      expect(snapshot['periodDate'], '2025-06-06');
      expect(snapshot['capturedAt'], createdAt.toIso8601String());
      expect(snapshot['metricsSchemaVersion'], 2);
      expect(snapshot['completionRate'], 1 / 3);
      expect(snapshot['totalTasks'], 3);
      expect(snapshot, {
        'id': '2025-06-06',
        'periodDate': '2025-06-06',
        'capturedAt': createdAt.toIso8601String(),
        'metricsSchemaVersion': 2,
        'totalTasks': 3,
        'completedTasks': 1,
        'pendingTasks': 2,
        'completionRate': 1 / 3,
        'productivityScore': 33,
        'completedThisWeek': 1,
        'createdNotesThisWeek': 2,
        'weeklyProductivity': 20,
        'totalNotes': 2,
        'totalReminders': 2,
        'activeReminders': 1,
        'inactiveReminders': 1,
      });
      final validation = const BackupValidator().validate(export.content);
      expect(validation.status, BackupStatus.validV2);
      expect(validation.document!.toMap(), document);
      expect(validation.document!.toJson(), export.content);
      expect(data['notificationMappings'], {
        'reminders': [
          {'reminderId': 'reminder-1', 'notificationId': notificationId},
        ],
        'occurrences': [
          {
            'reminderId': 'reminder-1',
            'occurrenceAtMillis': dueDate.millisecondsSinceEpoch,
            'notificationId': occurrenceId,
          },
        ],
      });

      final stagingRoot = await Directory.systemTemp.createTemp(
        'nuvora_export_staging_',
      );
      addTearDown(() => stagingRoot.delete(recursive: true));
      final staging = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final prepared = await staging.prepare(validation.document!);
      final sources = <SqliteDatasourceBase>[
        tasks,
        categories,
        notes,
        reminders,
        settings,
        analytics,
      ];
      await staging.withStaging(prepared.id, (session) async {
        expect(session.result.backupVersion, 2);
        expect(session.result.notificationMappingsAbsent, isFalse);
        final mappings = await session.readNotificationMappings();
        expect(mappings.reminders, [
          {'reminder_id': 'reminder-1', 'notification_id': notificationId},
        ]);
        expect(mappings.occurrences, [
          {
            'reminder_id': 'reminder-1',
            'occurrence_at': dueDate.millisecondsSinceEpoch,
            'notification_id': occurrenceId,
          },
        ]);
        for (final name in BackupDatasetName.values) {
          final source = sources[name.index];
          final original = await source.withDatabase(
            (db) => db.query(source.tableName, orderBy: 'id ASC'),
          );
          final staged = [...await session.readDataset(name)]
            ..sort((a, b) => a['id'].toString().compareTo(b['id'].toString()));
          expect(
            staged,
            original,
            reason: 'Export/staging differs for ${name.name}',
          );
          expect(session.result.recordCounts[name], original.length);
        }
      });
      await staging.delete(prepared.id);

      expect(await tasks.getTasks(), isEmpty);
      expect(await notes.getNotes(), isEmpty);
      expect(
        (await reminders.getReminders()).map((reminder) => reminder.id),
        containsAll(['reminder-note-link', 'reminder-task-link']),
      );
      expect(await tasks.getTasksForExport(), hasLength(1));
      expect(await notes.getNotesForExport(), hasLength(1));
      expect(await reminders.getRemindersForExport(), hasLength(3));
      expect(await analytics.getHistory(), hasLength(1));
    },
  );
}
