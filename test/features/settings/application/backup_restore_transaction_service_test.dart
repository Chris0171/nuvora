import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/services/insights_calculator.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/onboarding/application/onboarding_recovery_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_transaction_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'backup_document_test.dart' as fixtures;

class _PausedTaskRepository extends TaskRepositoryImpl {
  _PausedTaskRepository({required super.dataSource});

  final started = Completer<void>();
  final resume = Completer<void>();
  bool pause = true;

  @override
  Future<List<Task>> getTasks() async {
    if (pause) {
      pause = false;
      started.complete();
      await resume.future;
    }
    return super.getTasks();
  }
}

class _PausedReminderRepository extends ReminderRepositoryImpl {
  _PausedReminderRepository({required super.dataSource});

  final started = Completer<void>();
  final resume = Completer<void>();
  bool pause = true;

  @override
  Future<Reminder?> getReminderById(String reminderId) async {
    if (pause) {
      pause = false;
      started.complete();
      await resume.future;
    }
    return super.getReminderById(reminderId);
  }
}

Future<void> _writeFromIsolate((String, String, SendPort) request) async {
  final (path, id, response) = request;
  try {
    sqfliteFfiInit();
    final connection = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    try {
      await connection.execute('PRAGMA busy_timeout = 100');
      await connection.insert('categories', {'id': id, 'name': 'Isolate'});
    } finally {
      await connection.close();
    }
    response.send(('inserted', null));
  } on DatabaseException catch (error) {
    response.send(('database-error', error.getResultCode()));
  } catch (error) {
    response.send(('unexpected-error', error.toString()));
  }
}

Future<Object?> _runIsolateWriter(String path, String id) async {
  final response = ReceivePort();
  final exited = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(_writeFromIsolate, (
      path,
      id,
      response.sendPort,
    ), onExit: exited.sendPort);
    final result = await response.first.timeout(const Duration(seconds: 20));
    await exited.first.timeout(const Duration(seconds: 20));
    return result;
  } finally {
    isolate?.kill(priority: Isolate.immediate);
    response.close();
    exited.close();
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory root;
  late NuvoraDatabase database;
  late SQLiteTaskDataSource tasks;
  late SQLiteCategoryDataSource categories;
  late SQLiteNoteDataSource notes;
  late SQLiteReminderDataSource reminders;
  late SQLiteSettingsLocalDataSource settings;
  late SQLiteAnalyticsSnapshotDataSource analytics;
  late BackupRestoreStagingService staging;

  const tables = [
    'categories',
    'notes',
    'tasks',
    'reminders',
    'user_settings',
    'analytics_snapshots',
    'reminder_notification_ids',
    'reminder_notification_occurrences',
  ];

  Future<Map<String, List<Map<String, Object?>>>> readAll() =>
      tasks.withDatabase(
        (db) async => {
          for (final table in tables) table: await db.query(table),
        },
      );

  BackupDocument document(Map<String, dynamic> json) {
    final result = const BackupValidator().validate(jsonEncode(json));
    expect(result.status, BackupStatus.validV2);
    return result.document!;
  }

  Map<String, dynamic> currentBackup() {
    final data = fixtures.fixture();
    (data['data'] as Map<String, dynamic>)['notificationMappings'] = {
      'reminders': [
        {'reminderId': 'r1', 'notificationId': 1000000000},
      ],
      'occurrences': [
        {
          'reminderId': 'r1',
          'occurrenceAtMillis': 1743298200000,
          'notificationId': 1000000001,
        },
      ],
    };
    return data;
  }

  Future<BackupStagingResult> prepare(Map<String, dynamic> data) =>
      staging.prepare(document(data));

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nuvora_restore_apply_');
    database = NuvoraDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, NuvoraDatabase.filename),
    );
    tasks = SQLiteTaskDataSource(sharedDatabase: database);
    categories = SQLiteCategoryDataSource(sharedDatabase: database);
    notes = SQLiteNoteDataSource(sharedDatabase: database);
    reminders = SQLiteReminderDataSource(sharedDatabase: database);
    settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
    analytics = SQLiteAnalyticsSnapshotDataSource(sharedDatabase: database);
    staging = BackupRestoreStagingService.forTesting(
      root: Directory(p.join(root.path, 'staging')),
    );
    await database.initialize();
    await tasks.withDatabase((db) async {
      await db.insert('categories', {'id': 'old-c', 'name': 'Old'});
      await db.insert('tasks', {
        'id': 'old-t',
        'title': 'Old',
        'created_at': 1,
        'updated_at': 1,
        'is_completed': 0,
        'priority': 'high',
        'repeat_type': 'none',
        'category_id': 'old-c',
      });
      await db.insert('notes', {
        'id': 'old-n',
        'title': 'Old',
        'content': 'Old',
        'created_at': 1,
        'updated_at': 1,
        'is_pinned': 0,
      });
      await db.insert('reminders', {
        'id': 'old-r',
        'title': 'Old',
        'scheduled_at': 1,
        'reminder_type': 'task',
        'is_active': 1,
        'related_item_id': 'old-t',
        'created_at': 1,
        'updated_at': 1,
      });
      await db.insert('user_settings', {'id': 1, 'language': 'old'});
      await db.insert('analytics_snapshots', {
        'id': '2025-01-01',
        'period_date': '2025-01-01',
        'captured_at': 1,
        'metrics_schema_version': 2,
        'total_tasks': 0,
        'completed_tasks': 0,
        'pending_tasks': 0,
        'completion_rate': 0.0,
        'productivity_score': 0,
        'completed_this_week': 0,
        'created_notes_this_week': 0,
        'weekly_productivity': 0,
        'total_notes': 0,
        'total_reminders': 0,
        'active_reminders': 0,
        'inactive_reminders': 0,
      });
      await db.insert('reminder_notification_ids', {
        'reminder_id': 'old-r',
        'notification_id': 1000000009,
      });
      await db.insert('reminder_notification_occurrences', {
        'reminder_id': 'old-r',
        'occurrence_at': 123,
        'notification_id': 1000000010,
      });
    });
  });

  tearDown(() async {
    await database.close();
    await root.delete(recursive: true);
  });

  test(
    'restore generation rolls back on failure and persists after commit',
    () async {
      Future<int> generation() => tasks.withDatabase(
        (db) async =>
            (await db.query('nuvora_data_generation')).single['generation']!
                as int,
      );
      final prepared = await prepare(currentBackup());
      expect(await generation(), 0);
      await expectLater(
        BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
          hook: (phase, _) async {
            if (phase == 'before-verify') throw StateError('injected failure');
          },
        ).apply(prepared.id),
        throwsA(
          isA<BackupApplyException>().having(
            (error) => error.outcome,
            'outcome',
            BackupApplyOutcome.notCommitted,
          ),
        ),
      );
      expect(await generation(), 0);
      await BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
      ).apply(prepared.id);
      expect(await generation(), 1);
      await database.close();
      await database.initialize();
      expect(await generation(), 1);
      await staging.delete(prepared.id);
    },
  );

  test(
    'onboarding work paused after reservation cannot write after restore',
    () async {
      final oldTask = (await tasks.getTasksForExport()).single;
      final draft = Task(
        id: 'draft',
        title: 'Onboarding draft',
        createdAt: oldTask.createdAt,
        isCompleted: false,
        priority: oldTask.priority,
        repeatType: oldTask.repeatType,
      );
      final taskRepository = _PausedTaskRepository(dataSource: tasks);
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepositoryImpl(dataSource: settings),
          ),
          taskControllerProvider.overrideWithValue(
            TaskController(repository: taskRepository),
          ),
          reminderControllerProvider.overrideWithValue(
            ReminderController(
              repository: ReminderRepositoryImpl(dataSource: reminders),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final oldSettings = await container.read(userSettingsProvider.future);
      final creation = container.read(onboardingCreationProvider);
      final pending = creation.createTask(
        draft,
        dataGeneration: oldSettings.dataGeneration,
      );
      final rejected = expectLater(pending, throwsA(isA<StaleDataException>()));
      await taskRepository.started.future;
      try {
        final prepared = await prepare(currentBackup());
        await BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(prepared.id);
        final restored = await readAll();
        taskRepository.resume.complete();
        await rejected;
        expect(await readAll(), restored);

        final controller = container.read(userSettingsProvider.notifier);
        await expectLater(
          controller.updateOnboardingProgress(
            stage: OnboardingStage.reminder,
            dataGeneration: oldSettings.dataGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          controller.replaceOnboardingEntityReservation(
            task: true,
            expectedId: 'old-id',
            dataGeneration: oldSettings.dataGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          creation.finishOnboarding(dataGeneration: oldSettings.dataGeneration),
          throwsA(isA<StaleDataException>()),
        );
        expect(await readAll(), restored);

        final freshSettings = await settings.getSettings();
        await creation.createTask(
          draft,
          dataGeneration: freshSettings.dataGeneration,
        );
        expect(
          (await tasks.getTasksForExport()).any(
            (task) =>
                task.id == freshSettings.onboardingTaskId &&
                task.title == draft.title,
          ),
          isTrue,
        );
        await creation.finishTaskStep(
          dataGeneration: freshSettings.dataGeneration,
        );
        expect(
          (await settings.getSettings()).onboardingStage,
          OnboardingStage.reminder,
        );
        await tasks.createTask(draft.copyWith(id: 'independent-task'));
        expect(
          (await tasks.getTasksForExport()).any(
            (task) => task.id == 'independent-task',
          ),
          isTrue,
        );
        await staging.delete(prepared.id);
      } finally {
        if (!taskRepository.resume.isCompleted) {
          taskRepository.resume.complete();
        }
        await rejected;
      }
    },
  );

  test(
    'onboarding reminder reserved before restore cannot be created later',
    () async {
      final old = (await reminders.getRemindersForExport()).single;
      final draft = Reminder(
        id: 'draft',
        title: 'Onboarding reminder',
        scheduledAt: old.scheduledAt,
        type: old.type,
        isActive: old.isActive,
        createdAt: old.createdAt,
      );
      final reminderRepository = _PausedReminderRepository(
        dataSource: reminders,
      );
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepositoryImpl(dataSource: settings),
          ),
          reminderControllerProvider.overrideWithValue(
            ReminderController(repository: reminderRepository),
          ),
        ],
      );
      addTearDown(container.dispose);
      final generation = (await container.read(
        userSettingsProvider.future,
      )).dataGeneration;
      final creation = container.read(onboardingCreationProvider);
      final rejected = expectLater(
        creation.createReminder(draft, dataGeneration: generation),
        throwsA(isA<StaleDataException>()),
      );
      await reminderRepository.started.future;
      try {
        final prepared = await prepare(currentBackup());
        await BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(prepared.id);
        final restored = await readAll();
        reminderRepository.resume.complete();
        await rejected;
        expect(await readAll(), restored);
        final fresh = await settings.getSettings();
        await creation.createReminder(
          draft,
          dataGeneration: fresh.dataGeneration,
        );
        final updatedSettings = await settings.getSettings();
        expect(
          (await reminders.getRemindersForExport()).any(
            (reminder) =>
                reminder.id == updatedSettings.onboardingReminderId &&
                reminder.title == draft.title,
          ),
          isTrue,
        );
        await reminders.createReminder(
          draft.copyWith(id: 'independent-reminder'),
        );
        expect(
          (await reminders.getRemindersForExport()).any(
            (reminder) => reminder.id == 'independent-reminder',
          ),
          isTrue,
        );
        await staging.delete(prepared.id);
      } finally {
        if (!reminderRepository.resume.isCompleted) {
          reminderRepository.resume.complete();
        }
        await rejected;
      }
    },
  );

  test('scheduler SQLite writes reject old reminders after restore', () async {
    final oldReminder = (await reminders.getRemindersForExport()).single;
    final backup = currentBackup();
    (((backup['data'] as Map<String, dynamic>)['reminders'] as List).single
            as Map<String, dynamic>)['timeZone'] =
        null;
    final prepared = await prepare(backup);
    await BackupRestoreTransactionService.forTesting(
      staging: staging,
      database: database,
    ).apply(prepared.id);
    final restored = await readAll();
    await expectLater(
      reminders.setTimeZoneIfMissing(
        'r1',
        'UTC',
        dataGeneration: oldReminder.dataGeneration,
      ),
      throwsA(isA<StaleDataException>()),
    );
    await expectLater(
      reminders.notificationIdFor('r1', {
        1000000000,
      }, dataGeneration: oldReminder.dataGeneration),
      throwsA(isA<StaleDataException>()),
    );
    await expectLater(
      reminders.occurrenceNotificationIdFor('r1', 1743298200000, {
        1000000001,
      }, dataGeneration: oldReminder.dataGeneration),
      throwsA(isA<StaleDataException>()),
    );
    expect(await readAll(), restored);
    final freshReminder = (await reminders.getRemindersForExport()).single;
    await reminders.setTimeZoneIfMissing(
      'r1',
      'UTC',
      dataGeneration: freshReminder.dataGeneration,
    );
    expect((await reminders.getRemindersForExport()).single.timeZone, 'UTC');
    expect(
      await reminders.notificationIdFor('r1', {
        1000000000,
      }, dataGeneration: freshReminder.dataGeneration),
      isNot(1000000000),
    );
    expect(
      await reminders.occurrenceNotificationIdFor('r1', 1743298200000, {
        1000000001,
      }, dataGeneration: freshReminder.dataGeneration),
      isNot(1000000001),
    );
    await staging.delete(prepared.id);
  });

  test(
    'restored generation rejects old entities and accepts reloaded edits',
    () async {
      await tasks.withDatabase((db) async {
        await db.update(
          'tasks',
          {'id': 't1'},
          where: 'id = ?',
          whereArgs: ['old-t'],
        );
        await db.update('notes', {'id': 'n1'});
        await db.update('reminders', {'id': 'r1'});
      });
      final oldTask = (await tasks.getTasksForExport()).single;
      final oldNote = (await notes.getNotesForExport()).single;
      final oldReminder = (await reminders.getRemindersForExport()).single;
      final oldCategory = (await categories.getCategories()).single;
      final oldSettings = await settings.getSettings();
      final oldAnalyticsGeneration = await analytics.getDataGeneration();
      final captureDate = DateTime(2045, 1, 1);
      final derivedSnapshot = InsightsSnapshot.fromMetrics(
        capturedAt: captureDate,
        metrics: InsightsCalculator().calculate(
          tasks: [oldTask],
          notes: [oldNote],
          reminders: [oldReminder],
          now: captureDate,
        ),
      );
      expect(oldTask.dataGeneration, 0);
      final resume = Completer<void>();
      final oldOperation = () async {
        await resume.future;
        await tasks.updateTask(oldTask);
      }();
      final rejected = expectLater(
        oldOperation,
        throwsA(isA<StaleDataException>()),
      );
      try {
        final backup = currentBackup();
        final data = backup['data'] as Map<String, dynamic>;
        (data['tasks'] as List).single['deletedAt'] = null;
        final prepared = await prepare(backup);
        await BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(prepared.id);
        expect((await tasks.getTasksForExport()).single.title, 'Task');
        resume.complete();
        await rejected;
        await expectLater(
          notes.updateNote(oldNote),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          reminders.updateReminder(oldReminder),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          settings.saveSettings(oldSettings),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          tasks.deleteTask(oldTask.id, dataGeneration: oldTask.dataGeneration),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          tasks.updateTaskCompletion(
            taskId: oldTask.id,
            isCompleted: true,
            dataGeneration: oldTask.dataGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          notes.deleteNote(oldNote.id, dataGeneration: oldNote.dataGeneration),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          reminders.deleteReminder(
            oldReminder.id,
            dataGeneration: oldReminder.dataGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          reminders.setReminderActive(
            reminderId: oldReminder.id,
            isActive: true,
            dataGeneration: oldReminder.dataGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          tasks.createTask(
            oldTask.copyWith(
              id: 'old-category-task',
              categoryId: oldCategory.id,
              dataGeneration: oldCategory.dataGeneration,
            ),
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          reminders.createReminder(
            oldReminder.copyWith(
              id: 'old-linked-reminder',
              relatedItemId: oldTask.id,
              dataGeneration: oldTask.dataGeneration,
            ),
          ),
          throwsA(isA<StaleDataException>()),
        );
        await expectLater(
          analytics.insertIfAbsent(
            derivedSnapshot,
            dataGeneration: oldAnalyticsGeneration,
          ),
          throwsA(isA<StaleDataException>()),
        );
        expect(
          await analytics.getForPeriodDate(derivedSnapshot.periodDate),
          isNull,
        );
        expect((await tasks.getTasksForExport()).single.title, 'Task');
        expect((await notes.getNotesForExport()).single.title, 'Note');
        expect(
          (await reminders.getRemindersForExport()).single.title,
          'Reminder',
        );
        expect((await settings.getSettings()).language, 'es');
        final freshTask = (await tasks.getTasksForExport()).single;
        final freshNote = (await notes.getNotesForExport()).single;
        final freshReminder = (await reminders.getRemindersForExport()).single;
        final freshSettings = await settings.getSettings();
        expect(freshTask.dataGeneration, 1);
        expect(freshNote.dataGeneration, 1);
        expect(freshReminder.dataGeneration, 1);
        expect(freshSettings.dataGeneration, 1);
        final freshSnapshot = InsightsSnapshot.fromMetrics(
          capturedAt: captureDate,
          metrics: InsightsCalculator().calculate(
            tasks: [freshTask],
            notes: [freshNote],
            reminders: [freshReminder],
            now: captureDate,
          ),
        );
        expect(
          await analytics.insertIfAbsent(
            freshSnapshot,
            dataGeneration: freshTask.dataGeneration,
          ),
          isTrue,
        );
        await tasks.updateTask(freshTask.copyWith(title: 'New task'));
        await notes.updateNote(freshNote.copyWith(title: 'New note'));
        await reminders.updateReminder(
          freshReminder.copyWith(title: 'New reminder'),
        );
        await settings.saveSettings(freshSettings.copyWith(language: 'en'));
        expect((await tasks.getTasksForExport()).single.title, 'New task');
        expect((await notes.getNotesForExport()).single.title, 'New note');
        expect(
          (await reminders.getRemindersForExport()).single.title,
          'New reminder',
        );
        expect((await settings.getSettings()).language, 'en');
        await tasks.updateTaskCompletion(
          taskId: freshTask.id,
          isCompleted: true,
          dataGeneration: freshTask.dataGeneration,
        );
        await reminders.setReminderActive(
          reminderId: freshReminder.id,
          isActive: true,
          dataGeneration: freshReminder.dataGeneration,
        );
        expect((await tasks.getTasksForExport()).single.isCompleted, isTrue);
        expect(
          (await reminders.getRemindersForExport()).single.isActive,
          isTrue,
        );
        await notes.deleteNote(
          freshNote.id,
          dataGeneration: freshNote.dataGeneration,
        );
        await reminders.deleteReminder(
          freshReminder.id,
          dataGeneration: freshReminder.dataGeneration,
        );
        await tasks.deleteTask(
          freshTask.id,
          dataGeneration: freshTask.dataGeneration,
        );
        expect((await notes.getNotesForExport()).single.deletedAt, isNotNull);
        expect(
          (await reminders.getRemindersForExport()).single.deletedAt,
          isNotNull,
        );
        expect((await tasks.getTasksForExport()).single.deletedAt, isNotNull);
        final freshCategory = (await categories.getCategories()).single;
        await tasks.createTask(
          freshTask.copyWith(
            id: 'fresh-category-task',
            categoryId: freshCategory.id,
            dataGeneration: freshCategory.dataGeneration,
          ),
        );
        await reminders.createReminder(
          freshReminder.copyWith(
            id: 'fresh-linked-reminder',
            relatedItemId: freshTask.id,
            dataGeneration: freshTask.dataGeneration,
          ),
        );
        expect(
          (await tasks.getTasksForExport()).any(
            (task) => task.id == 'fresh-category-task',
          ),
          isTrue,
        );
        expect(
          (await reminders.getRemindersForExport()).any(
            (reminder) => reminder.id == 'fresh-linked-reminder',
          ),
          isTrue,
        );
        await staging.delete(prepared.id);
      } finally {
        if (!resume.isCompleted) resume.complete();
        await rejected;
      }
    },
  );

  test('an old edit queued during restore is rejected after commit', () async {
    await tasks.withDatabase(
      (db) => db.update(
        'tasks',
        {'id': 't1'},
        where: 'id = ?',
        whereArgs: ['old-t'],
      ),
    );
    final oldTask = (await tasks.getTasksForExport()).single;
    final backup = currentBackup();
    ((backup['data'] as Map<String, dynamic>)['tasks'] as List)
            .single['deletedAt'] =
        null;
    final prepared = await prepare(backup);
    final inside = Completer<void>();
    final release = Completer<void>();
    final applying = BackupRestoreTransactionService.forTesting(
      staging: staging,
      database: database,
      hook: (phase, _) async {
        if (phase == 'before-verify') {
          inside.complete();
          await release.future;
        }
      },
    ).apply(prepared.id);
    await inside.future;
    var finished = false;
    final edit = tasks.updateTask(oldTask).whenComplete(() => finished = true);
    final rejected = expectLater(edit, throwsA(isA<StaleDataException>()));
    try {
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(finished, isFalse);
    } finally {
      release.complete();
    }
    await applying;
    await rejected;
    expect((await tasks.getTasksForExport()).single.title, 'Task');
    await staging.delete(prepared.id);
  });

  test(
    'production restore applies and rejects edits from before the restore',
    () async {
      final before = await readAll();
      final backup = currentBackup();
      (((backup['data'] as Map<String, dynamic>)['tasks'] as List).single
              as Map<String, dynamic>)['deletedAt'] =
          null;
      final prepared = await prepare(backup);
      final productionDirectory = Directory(p.join(root.path, 'production'));
      await productionDirectory.create();
      final previousPath = await databaseFactoryFfi.getDatabasesPath();
      await databaseFactoryFfi.setDatabasesPath(productionDirectory.path);
      try {
        final productionSource = SQLiteTaskDataSource();
        await productionSource.withDatabase((db) async {
          await db.insert('categories', {'id': 'protected', 'name': 'Before'});
          await db.insert('tasks', {
            'id': 't1',
            'title': 'Old production task',
            'created_at': 1,
            'updated_at': 1,
            'is_completed': 0,
            'priority': 'high',
            'repeat_type': 'none',
          });
        });
        final oldTask = (await productionSource.getTasksForExport()).single;
        await BackupRestoreTransactionService(staging).apply(prepared.id);
        await expectLater(
          productionSource.updateTask(oldTask),
          throwsA(isA<StaleDataException>()),
        );
        final freshTask = (await productionSource.getTasksForExport()).single;
        expect(freshTask.title, 'Task');
        expect(freshTask.dataGeneration, 1);
        await productionSource.updateTask(freshTask.copyWith(title: 'Fresh'));
        final production = await databaseFactoryFfi.openDatabase(
          p.join(productionDirectory.path, NuvoraDatabase.filename),
          options: OpenDatabaseOptions(singleInstance: false),
        );
        try {
          expect(await production.query('categories'), [
            {'id': 'c1', 'name': 'Work'},
          ]);
          expect((await production.query('tasks')).single['title'], 'Fresh');
          expect(
            (await production.query(
              'nuvora_data_generation',
            )).single['generation'],
            1,
          );
          expect(
            await production.query('restore_notification_reconciliation'),
            hasLength(1),
          );
          expect(
            (await production.rawQuery(
              'PRAGMA integrity_check',
            )).single.values.single,
            'ok',
          );
        } finally {
          await production.close();
        }
        expect(await readAll(), before);
        expect(
          await tasks.withDatabase(
            (db) => db.query('restore_notification_reconciliation'),
          ),
          isEmpty,
        );
        expect((await staging.inspect(prepared.id)).id, prepared.id);
        expect(
          SqliteMaintenanceCoordinator.shared.state,
          SqliteMaintenanceState.idle,
        );
        await staging.delete(prepared.id);
      } finally {
        await NuvoraDatabase.shared.close();
        await databaseFactoryFfi.setDatabasesPath(previousPath);
      }
    },
  );

  for (final mode in ['IMMEDIATE', 'EXCLUSIVE']) {
    test(
      'a previous $mode writer must finish before the restore acquires its lock',
      () async {
        final before = await readAll();
        final prepared = await prepare(currentBackup());
        final other = await databaseFactoryFfi.openDatabase(
          p.join(root.path, NuvoraDatabase.filename),
          options: OpenDatabaseOptions(singleInstance: false),
        );
        var transactionOpen = false;
        var restoreEntered = false;
        try {
          await other.execute('BEGIN $mode');
          transactionOpen = true;
          await other.update(
            'reminder_notification_ids',
            {'notification_id': 1000000998},
            where: 'reminder_id = ?',
            whereArgs: ['old-r'],
          );
          final service = BackupRestoreTransactionService.forTesting(
            staging: staging,
            database: database,
            hook: (phase, _) async {
              if (phase == 'after-delete:tasks') restoreEntered = true;
            },
          );
          await expectLater(
            service.apply(prepared.id),
            throwsA(
              isA<BackupApplyException>()
                  .having(
                    (error) => error.outcome,
                    'outcome',
                    BackupApplyOutcome.notCommitted,
                  )
                  .having(
                    (error) => error.cause,
                    'cause',
                    isA<DatabaseException>().having(
                      (error) => error.getResultCode(),
                      'SQLite result code',
                      5,
                    ),
                  ),
            ),
          );
          expect(restoreEntered, isFalse);
          for (final table in tables.where(
            (table) => table != 'reminder_notification_ids',
          )) {
            expect(await other.query(table), before[table], reason: table);
          }
          expect(
            await other.query('restore_notification_reconciliation'),
            isEmpty,
          );
          expect(
            SqliteMaintenanceCoordinator.shared.state,
            SqliteMaintenanceState.idle,
          );
          await other.execute('COMMIT');
          transactionOpen = false;
          await service.apply(prepared.id);
          expect(restoreEntered, isTrue);
          final marker = await other.query(
            'restore_notification_reconciliation',
          );
          expect(jsonDecode(marker.single['previous_ids']! as String), [
            {'reminder_id': 'old-r', 'notification_id': 1000000998},
          ]);
          await staging.delete(prepared.id);
        } finally {
          if (transactionOpen) await other.execute('ROLLBACK');
          await other.close();
        }
      },
    );
  }

  for (final (phase, failRestore) in [
    ('after-begin', false),
    ('before-verify', false),
    ('before-verify', true),
  ]) {
    test('independent writer is blocked at $phase before '
        '${failRestore ? 'rollback' : 'commit'}', () async {
      final before = await readAll();
      final prepared = await prepare(currentBackup());
      final other = await databaseFactoryFfi.openDatabase(
        p.join(root.path, NuvoraDatabase.filename),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final inside = Completer<void>();
      final release = Completer<void>();
      Future<BackupStagingResult>? applying;
      try {
        await other.execute('PRAGMA busy_timeout = 100');
        final service = BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
          hook: (currentPhase, _) async {
            if (currentPhase != phase) return;
            inside.complete();
            await release.future;
            if (failRestore) throw StateError('injected restore failure');
          },
        );
        applying = service.apply(prepared.id);
        await inside.future.timeout(const Duration(seconds: 15));
        if (phase == 'after-begin') {
          for (final table in tables) {
            expect(await other.query(table), before[table], reason: table);
          }
          expect(
            await other.query('restore_notification_reconciliation'),
            isEmpty,
          );
          expect(
            await _runIsolateWriter(
              p.join(root.path, NuvoraDatabase.filename),
              'isolate-blocked',
            ),
            ('database-error', 5),
          );
        }
        await expectLater(
          other.insert('categories', {'id': 'outside', 'name': 'Outside'}),
          throwsA(
            isA<DatabaseException>().having(
              (error) => error.getResultCode(),
              'SQLite result code',
              5,
            ),
          ),
        );
        release.complete();
        if (failRestore) {
          await expectLater(
            applying,
            throwsA(
              isA<BackupApplyException>().having(
                (error) => error.outcome,
                'outcome',
                BackupApplyOutcome.notCommitted,
              ),
            ),
          );
          expect(await readAll(), before);
          expect(
            await other.query('restore_notification_reconciliation'),
            isEmpty,
          );
        } else {
          await applying;
          expect((await tasks.getTasksForExport()).single.id, 't1');
          expect(
            await other.query('restore_notification_reconciliation'),
            hasLength(1),
          );
        }
        applying = null;
        if (phase == 'after-begin') {
          expect(
            await _runIsolateWriter(
              p.join(root.path, NuvoraDatabase.filename),
              'isolate-after',
            ),
            ('inserted', null),
          );
        }
        await other.insert('categories', {'id': 'outside', 'name': 'Outside'});
        expect(
          (await other.rawQuery('PRAGMA integrity_check')).single.values.single,
          'ok',
        );
        await other.close();
        await database.close();
        await database.initialize();
        final reopened = await databaseFactoryFfi.openDatabase(
          p.join(root.path, NuvoraDatabase.filename),
          options: OpenDatabaseOptions(singleInstance: false),
        );
        try {
          expect(
            (await reopened.rawQuery(
              'PRAGMA integrity_check',
            )).single.values.single,
            'ok',
          );
          expect(
            await reopened.query(
              'categories',
              where: 'id = ?',
              whereArgs: ['outside'],
            ),
            hasLength(1),
          );
          expect(
            (await reopened.query('tasks')).single['id'],
            failRestore ? 'old-t' : 't1',
          );
        } finally {
          await reopened.close();
        }
        await staging.delete(prepared.id);
      } finally {
        if (!release.isCompleted) release.complete();
        if (applying != null) {
          try {
            await applying;
          } on BackupApplyException {
            if (!failRestore) rethrow;
          }
        }
        if (other.isOpen) await other.close();
      }
    });
  }

  test(
    'applies all six modules and notification mappings on one connection',
    () async {
      final backup = currentBackup();
      final data = backup['data'] as Map<String, dynamic>;
      final reminderRows = data['reminders'] as List;
      reminderRows.add({
        ...reminderRows.single as Map<String, dynamic>,
        'id': 'r2',
        'type': 'note',
        'relatedItemId': 'n1',
      });
      ((backup['metadata'] as Map<String, dynamic>)['recordCounts']
              as Map)['reminders'] =
          2;
      final prepared = await prepare(backup);
      final expected = <String, List<Map<String, Object?>>>{};
      await staging.withStaging(prepared.id, (session) async {
        for (final entry in {
          BackupDatasetName.categories: 'categories',
          BackupDatasetName.notes: 'notes',
          BackupDatasetName.tasks: 'tasks',
          BackupDatasetName.reminders: 'reminders',
          BackupDatasetName.settings: 'user_settings',
          BackupDatasetName.analytics: 'analytics_snapshots',
        }.entries) {
          expected[entry.value] = await session.readDataset(entry.key);
        }
        final mappings = await session.readNotificationMappings();
        expected['reminder_notification_ids'] = mappings.reminders;
        expected['reminder_notification_occurrences'] = mappings.occurrences;
      });

      final service = BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
      );
      final result = await service.apply(prepared.id);
      expect(result.backupVersion, 2);
      expect(await readAll(), expected);
      final marker = await tasks.withDatabase(
        (db) => db.query('restore_notification_reconciliation'),
      );
      expect(marker, hasLength(1));
      expect(jsonDecode(marker.single['previous_ids']! as String), [
        {'reminder_id': 'old-r', 'notification_id': 1000000009},
      ]);
      expect(jsonDecode(marker.single['previous_occurrences']! as String), [
        {
          'reminder_id': 'old-r',
          'occurrence_at': 123,
          'notification_id': 1000000010,
        },
      ]);
      expect((await categories.getCategories()).single.id, 'c1');
      expect((await tasks.getTasksForExport()).single.categoryId, 'c1');
      expect((await notes.getNotesForExport()).single.id, 'n1');
      final restoredReminders = await reminders.getRemindersForExport();
      expect(
        {for (final item in restoredReminders) item.id: item.relatedItemId},
        {'r1': 't1', 'r2': 'n1'},
      );
      expect((await settings.getSettings()).onboardingStage.name, 'taskReview');
      expect(
        (await settings.getSettings()).firstWeekStartDate,
        DateTime.utc(2025, 3, 30),
      );
      expect((await analytics.getHistory()).single.id, '2025-03-30');
      await categories.withDatabase(
        (db) => db.insert('categories', {'id': 'later', 'name': 'Later'}),
      );
      expect(await categories.getCategories(), hasLength(2));
      await staging.delete(prepared.id);
      await database.close();
      await database.initialize();
      expect((await tasks.getTasksForExport()).single.categoryId, 'c1');
      expect(await reminders.getRemindersForExport(), hasLength(2));
      expect((await analytics.getHistory()).single.id, '2025-03-30');
      expect(
        await tasks.withDatabase(
          (db) => db.query('restore_notification_reconciliation'),
        ),
        marker,
      );
    },
  );

  test('applies old v2 without inventing notification mappings', () async {
    final prepared = await prepare(fixtures.fixture());
    await BackupRestoreTransactionService.forTesting(
      staging: staging,
      database: database,
    ).apply(prepared.id);
    expect(await reminders.getNotificationIds(), isEmpty);
    expect(await reminders.getOccurrenceNotificationIds(), isEmpty);
    expect((await tasks.getTasksForExport()).single.id, 't1');
    await staging.delete(prepared.id);
  });

  test(
    'rejects v1 without an onboarding decision before maintenance',
    () async {
      final before = await readAll();
      final validation = const BackupValidator().validate(
        jsonEncode(fixtures.v1Fixture()),
      );
      expect(validation.status, BackupStatus.validV1);
      final prepared = await staging.prepare(validation.document!);
      await expectLater(
        BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(prepared.id),
        throwsA(
          isA<BackupApplyException>().having(
            (error) => error.outcome,
            'outcome',
            BackupApplyOutcome.notCommitted,
          ),
        ),
      );
      expect(await readAll(), before);
      expect(
        await tasks.withDatabase(
          (db) => db.query('restore_notification_reconciliation'),
        ),
        isEmpty,
      );
      expect(
        SqliteMaintenanceCoordinator.shared.state,
        SqliteMaintenanceState.idle,
      );
      await staging.delete(prepared.id);
    },
  );

  test('retains the staging lease when a staged read fails', () async {
    final before = await readAll();
    var failRead = false;
    final failingStaging = BackupRestoreStagingService.forTesting(
      root: Directory(p.join(root.path, 'read-failure')),
      hook: (phase, _) async {
        if (failRead && phase == 'read:tasks') {
          throw StateError('staging read failed');
        }
      },
    );
    final prepared = await failingStaging.prepare(document(currentBackup()));
    failRead = true;
    await expectLater(
      BackupRestoreTransactionService.forTesting(
        staging: failingStaging,
        database: database,
      ).apply(prepared.id),
      throwsA(
        isA<BackupApplyException>().having(
          (error) => error.outcome,
          'outcome',
          BackupApplyOutcome.notCommitted,
        ),
      ),
    );
    expect(await readAll(), before);
    expect(
      await tasks.withDatabase(
        (db) => db.query('restore_notification_reconciliation'),
      ),
      isEmpty,
    );
    expect(
      SqliteMaintenanceCoordinator.shared.state,
      SqliteMaintenanceState.idle,
    );
    await expectLater(
      failingStaging.inspect(prepared.id),
      throwsA(isA<BackupStagingException>()),
    );
  });

  test('replaces populated tables with empty datasets', () async {
    final backup = currentBackup();
    final data = backup['data'] as Map<String, dynamic>;
    final counts =
        (backup['metadata'] as Map<String, dynamic>)['recordCounts']
            as Map<String, dynamic>;
    for (final name in [
      'categories',
      'tasks',
      'notes',
      'reminders',
      'analytics',
    ]) {
      data[name] = <Object>[];
      counts[name] = 0;
    }
    data['notificationMappings'] = {
      'reminders': <Object>[],
      'occurrences': <Object>[],
    };
    final prepared = await prepare(backup);
    await BackupRestoreTransactionService.forTesting(
      staging: staging,
      database: database,
    ).apply(prepared.id);
    final rows = await readAll();
    for (final table in tables.where((table) => table != 'user_settings')) {
      expect(rows[table], isEmpty, reason: table);
    }
    expect(rows['user_settings'], hasLength(1));
    await staging.delete(prepared.id);
  });

  for (final phase in [
    'after-delete:tasks',
    'after-insert:tasks',
    'before-verify',
  ]) {
    test('rolls back and releases leases after $phase failure', () async {
      final before = await readAll();
      final prepared = await prepare(currentBackup());
      final service = BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
        hook: (current, transaction) async {
          if (current != phase) return;
          if (phase == 'before-verify') {
            await transaction.update('tasks', {'title': 'tampered'});
          } else {
            throw StateError('injected $phase failure');
          }
        },
      );
      await expectLater(
        service.apply(prepared.id),
        throwsA(
          isA<BackupApplyException>().having(
            (error) => error.outcome,
            'outcome',
            BackupApplyOutcome.notCommitted,
          ),
        ),
      );
      expect(await readAll(), before);
      expect(
        SqliteMaintenanceCoordinator.shared.state,
        SqliteMaintenanceState.idle,
      );
      expect((await staging.inspect(prepared.id)).id, prepared.id);
      expect(
        await tasks.withDatabase(
          (db) => db.query('restore_notification_reconciliation'),
        ),
        isEmpty,
      );
      await BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
      ).apply(prepared.id);
      expect((await tasks.getTasksForExport()).single.id, 't1');
      await staging.delete(prepared.id);
    });
  }

  for (final operation in ['DELETE', 'INSERT']) {
    test('rolls back a real SQLite $operation failure', () async {
      final before = await readAll();
      final prepared = await prepare(currentBackup());
      final schemaConnection = await databaseFactoryFfi.openDatabase(
        p.join(root.path, NuvoraDatabase.filename),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      try {
        await schemaConnection.execute(
          "CREATE TRIGGER reject_restore BEFORE $operation ON tasks "
          "BEGIN SELECT RAISE(ABORT, 'restore test failure'); END",
        );
      } finally {
        await schemaConnection.close();
      }
      await expectLater(
        BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(prepared.id),
        throwsA(
          isA<BackupApplyException>().having(
            (error) => error.outcome,
            'outcome',
            BackupApplyOutcome.notCommitted,
          ),
        ),
      );
      expect(await readAll(), before);
      expect(
        SqliteMaintenanceCoordinator.shared.state,
        SqliteMaintenanceState.idle,
      );
      expect((await staging.inspect(prepared.id)).id, prepared.id);
      await staging.delete(prepared.id);
    });
  }

  test(
    'reports a committed transaction if staging lease release fails',
    () async {
      var failRelease = false;
      final failingStaging = BackupRestoreStagingService.forTesting(
        root: Directory(p.join(root.path, 'release-failure')),
        hook: (phase, _) async {
          if (failRelease && phase == 'release-lease') {
            throw StateError('staging lease release failed');
          }
        },
      );
      final prepared = await failingStaging.prepare(document(currentBackup()));
      failRelease = true;
      await expectLater(
        BackupRestoreTransactionService.forTesting(
          staging: failingStaging,
          database: database,
        ).apply(prepared.id),
        throwsA(
          isA<BackupApplyException>().having(
            (error) => error.outcome,
            'outcome',
            BackupApplyOutcome.committed,
          ),
        ),
      );
      expect((await tasks.getTasksForExport()).single.id, 't1');
      expect(
        SqliteMaintenanceCoordinator.shared.state,
        SqliteMaintenanceState.idle,
      );
      await expectLater(
        failingStaging.inspect(prepared.id),
        throwsA(isA<BackupStagingException>()),
      );
    },
  );

  test(
    'drains active work and holds both leases until application finishes',
    () async {
      final prepared = await prepare(currentBackup());
      final started = Completer<void>();
      final finishActive = Completer<void>();
      final inside = Completer<void>();
      final finishRestore = Completer<void>();
      final active = tasks.withDatabase((db) async {
        started.complete();
        await finishActive.future;
        await db.query('tasks');
      });
      await started.future;
      final service = BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
        hook: (phase, _) async {
          if (phase == 'after-delete:tasks') {
            inside.complete();
            await finishRestore.future;
          }
        },
      );
      final applying = service.apply(prepared.id);
      while (SqliteMaintenanceCoordinator.shared.state ==
          SqliteMaintenanceState.idle) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(inside.isCompleted, isFalse);
      finishActive.complete();
      await active;
      await inside.future;
      var readFinished = false;
      final read = tasks.getTasksForExport().then((value) {
        readFinished = true;
        return value;
      });
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(readFinished, isFalse);
      await expectLater(
        staging.inspect(prepared.id),
        throwsA(isA<BackupStagingException>()),
      );
      finishRestore.complete();
      await applying;
      expect((await read).single.id, 't1');
      expect(
        SqliteMaintenanceCoordinator.shared.state,
        SqliteMaintenanceState.idle,
      );
      await staging.delete(prepared.id);
    },
  );
}
