import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory directory;
  late String path;
  late NuvoraDatabase database;
  late SQLiteTaskDataSource tasks;
  late SQLiteCategoryDataSource categories;
  late SQLiteNoteDataSource notes;
  late SQLiteReminderDataSource reminders;
  late SQLiteSettingsLocalDataSource settings;
  late SQLiteAnalyticsSnapshotDataSource analytics;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('nuvora_unified_');
    path = p.join(directory.path, NuvoraDatabase.filename);
    database = NuvoraDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: path,
    );
    tasks = SQLiteTaskDataSource(sharedDatabase: database);
    categories = SQLiteCategoryDataSource(sharedDatabase: database);
    notes = SQLiteNoteDataSource(sharedDatabase: database);
    reminders = SQLiteReminderDataSource(sharedDatabase: database);
    settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
    analytics = SQLiteAnalyticsSnapshotDataSource(sharedDatabase: database);
  });

  tearDown(() async {
    await database.close();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test(
    'default datasources open only nuvora.db in the resolved directory',
    () async {
      final previous = await databaseFactoryFfi.getDatabasesPath();
      await databaseFactoryFfi.setDatabasesPath(directory.path);
      try {
        await NuvoraDatabase.shared.initialize();
        await Future.wait([
          SQLiteTaskDataSource().getTasks(),
          SQLiteCategoryDataSource().getCategories(),
          SQLiteNoteDataSource().getNotes(),
          SQLiteReminderDataSource().getReminders(),
          SQLiteSettingsLocalDataSource().getSettings(),
          SQLiteAnalyticsSnapshotDataSource().getHistory(),
        ]);
        expect(directory.listSync().map((entry) => p.basename(entry.path)), [
          NuvoraDatabase.filename,
        ]);
      } finally {
        await NuvoraDatabase.shared.close();
        await databaseFactoryFfi.setDatabasesPath(previous);
      }
    },
  );

  test(
    'every datasource uses the identical SQLite file and sees shared writes',
    () async {
      await database.initialize();
      final sources = <SqliteDatasourceBase>[
        tasks,
        categories,
        notes,
        reminders,
        settings,
        analytics,
      ];
      for (var i = 0; i < sources.length; i++) {
        await sources[i].withDatabase((db) async {
          final files = await db.query('pragma_database_list');
          final main = files.singleWhere((row) => row['name'] == 'main');
          expect(
            await FileSystemEntity.identical(main['file']! as String, path),
            isTrue,
          );
          await db.insert('categories', {'id': 'c$i', 'name': 'Category $i'});
        });
      }
      for (final source in sources) {
        expect(
          await source.withDatabase((db) => db.query('categories')),
          hasLength(sources.length),
        );
      }
      final inspection = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      try {
        expect(await inspection.query('categories'), hasLength(sources.length));
      } finally {
        await inspection.close();
      }
      expect(directory.listSync().map((entry) => p.basename(entry.path)), [
        NuvoraDatabase.filename,
      ]);
    },
  );

  test(
    'initializes one complete database for concurrent datasource opens',
    () async {
      await Future.wait([
        database.initialize(),
        tasks.getTasks(),
        categories.getCategories(),
        notes.getNotes(),
        reminders.getReminders(),
        settings.getSettings(),
        analytics.getHistory(),
      ]);
      final inspection = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      try {
        expect(await inspection.getVersion(), NuvoraDatabase.schemaVersion);
        final tables = await inspection.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
        );
        expect(
          tables.map((row) => row['name']),
          unorderedEquals([
            'tasks',
            'categories',
            'notes',
            'reminders',
            'reminder_notification_ids',
            'reminder_notification_occurrences',
            'user_settings',
            'analytics_snapshots',
            'restore_notification_reconciliation',
            'nuvora_data_generation',
          ]),
        );
        final indexes = await inspection.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%'",
        );
        expect(indexes, hasLength(8));
      } finally {
        await inspection.close();
      }
      expect(directory.listSync().map((entry) => p.basename(entry.path)), [
        NuvoraDatabase.filename,
      ]);
    },
  );

  test('upgrades unified v1 without changing existing data', () async {
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) async {
          for (final source in <SqliteDatasourceBase>[
            tasks,
            categories,
            notes,
            reminders,
            settings,
            analytics,
          ]) {
            await source.databaseOpenOptions().onCreate!(
              db,
              source.databaseVersion,
            );
          }
        },
      ),
    );
    await oldDatabase.insert('categories', {'id': 'existing', 'name': 'Work'});
    await oldDatabase.close();
    await database.initialize();
    expect((await categories.getCategories()).single.id, 'existing');
    expect(
      await tasks.withDatabase(
        (db) => db.query('restore_notification_reconciliation'),
      ),
      isEmpty,
    );
    final inspection = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    expect(await inspection.getVersion(), NuvoraDatabase.schemaVersion);
    expect(await inspection.query('nuvora_data_generation'), [
      {'id': 1, 'generation': 0},
    ]);
    await inspection.close();
  });

  test('upgrades unified v2 and initializes the generation', () async {
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        singleInstance: false,
        onCreate: (db, _) async {
          for (final source in <SqliteDatasourceBase>[
            tasks,
            categories,
            notes,
            reminders,
            settings,
            analytics,
          ]) {
            await source.databaseOpenOptions().onCreate!(
              db,
              source.databaseVersion,
            );
          }
          await db.execute('''
            CREATE TABLE restore_notification_reconciliation (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              previous_ids TEXT NOT NULL,
              previous_occurrences TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await oldDatabase.insert('categories', {'id': 'existing', 'name': 'Work'});
    await oldDatabase.close();
    await database.initialize();
    expect((await categories.getCategories()).single.id, 'existing');
    expect(
      await tasks.withDatabase((db) => db.query('nuvora_data_generation')),
      [
        {'id': 1, 'generation': 0},
      ],
    );
  });

  test(
    'persists all modules, relationships and JSON export after reopen',
    () async {
      final now = DateTime.utc(2025, 6, 6);
      await database.initialize();
      await categories.createCategory(const Category(id: 'c1', name: 'Work'));
      await tasks.createTask(
        Task(
          id: 't1',
          title: 'Task',
          createdAt: now,
          updatedAt: now,
          isCompleted: false,
          priority: Priority.high,
          categoryId: 'c1',
          repeatType: RepeatType.weekly,
        ),
      );
      await notes.createNote(
        Note(
          id: 'n1',
          title: 'Note',
          content: 'text',
          createdAt: now,
          updatedAt: now,
          isPinned: true,
          archived: true,
        ),
      );
      await tasks.updateTask(
        (await tasks.getTasks()).single.copyWith(title: 'Updated task'),
      );
      await notes.updateNote(
        (await notes.getArchivedNotes()).single.copyWith(
          content: 'Updated note',
        ),
      );
      await reminders.createReminder(
        Reminder(
          id: 'r1',
          title: 'Reminder',
          scheduledAt: now,
          relatedItemId: 't1',
          type: ReminderType.task,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reminders.createReminder(
        Reminder(
          id: 'r2',
          title: 'Note reminder',
          scheduledAt: now,
          relatedItemId: 'n1',
          type: ReminderType.note,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final notificationId = await reminders.notificationIdFor('r1', {});
      final occurrenceId = await reminders.occurrenceNotificationIdFor(
        'r1',
        now.millisecondsSinceEpoch,
        {},
      );
      await settings.saveSettings(
        UserSettings(
          firstWeekStartDate: DateTime(2025, 6, 6),
          onboardingStage: OnboardingStage.taskReview,
          onboardingTaskId: 't1',
          onboardingReminderId: 'r1',
        ),
      );
      await analytics.insertIfAbsent(
        InsightsSnapshot(
          id: '2025-06-06',
          periodDate: '2025-06-06',
          capturedAt: now,
          metricsSchemaVersion: 2,
          totalTasks: 1,
          completedTasks: 0,
          pendingTasks: 1,
          completionRate: 0,
          productivityScore: 0,
          completedThisWeek: 0,
          createdNotesThisWeek: 1,
          weeklyProductivity: 0,
          totalNotes: 1,
          totalReminders: 2,
          activeReminders: 2,
          inactiveReminders: 0,
        ),
      );
      await database.close();
      await database.initialize();

      expect((await tasks.getTasks()).single.categoryId, 'c1');
      expect((await tasks.getTasks()).single.title, 'Updated task');
      expect((await tasks.getTasks()).single.repeatType, RepeatType.weekly);
      expect((await categories.getCategories()).single.id, 'c1');
      expect((await notes.getArchivedNotes()).single.isPinned, isTrue);
      expect((await notes.getArchivedNotes()).single.content, 'Updated note');
      expect(
        (await reminders.getRemindersByRelatedItemId('t1')).single.id,
        'r1',
      );
      expect(
        (await reminders.getRemindersByRelatedItemId('n1')).single.id,
        'r2',
      );
      expect((await reminders.getNotificationIds())['r1'], notificationId);
      expect(
        (await reminders.getOccurrenceNotificationIds())[(
          'r1',
          now.millisecondsSinceEpoch,
        )],
        occurrenceId,
      );
      final restored = await settings.getSettings();
      expect(restored.onboardingStage, OnboardingStage.taskReview);
      expect(restored.onboardingTaskId, 't1');
      expect(restored.firstWeekStartDate, DateTime.utc(2025, 6, 6));
      expect((await analytics.getHistory()).single.periodDate, '2025-06-06');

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
        clock: () => now,
        appVersion: () async => '1.0.0+1',
        backupId: () => 'unified-backup',
      ).createExport();
      expect(
        const BackupValidator().validate(export.content).status,
        BackupStatus.validV2,
      );
      final data =
          (jsonDecode(export.content) as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      expect(data['tasks'], hasLength(1));
      expect(data['categories'], hasLength(1));
      expect(data['notes'], hasLength(1));
      expect(data['reminders'], hasLength(2));
      expect(data['analytics'], hasLength(1));
      expect((data['tasks'] as List).single['categoryId'], 'c1');
      expect(
        (data['tasks'] as List).single['createdAt'],
        now.toIso8601String(),
      );
      expect((data['settings'] as Map)['onboardingStage'], 'taskReview');
      expect((data['settings'] as Map)['firstWeekStartDate'], '2025-06-06');
      expect(data['notificationMappings'], {
        'reminders': [
          {'reminderId': 'r1', 'notificationId': notificationId},
        ],
        'occurrences': [
          {
            'reminderId': 'r1',
            'occurrenceAtMillis': now.millisecondsSinceEpoch,
            'notificationId': occurrenceId,
          },
        ],
      });
      final root = jsonDecode(export.content) as Map<String, dynamic>;
      expect((root['metadata'] as Map)['schemaVersions'], {
        'tasks': 3,
        'categories': 1,
        'notes': 2,
        'reminders': 4,
        'settings': 8,
        'analytics': 1,
      });

      expect(directory.listSync().map((entry) => p.basename(entry.path)), [
        NuvoraDatabase.filename,
      ]);
      final beforeStaging = await File(path).readAsBytes();
      final staging = BackupRestoreStagingService.forTesting(
        root: Directory(p.join(directory.path, 'staging')),
      );
      final prepared = await staging.prepare(
        const BackupValidator().validate(export.content).document!,
      );
      expect(prepared.notificationMappingsAbsent, isFalse);
      await staging.withStaging(prepared.id, (session) async {
        final staged = await session.readNotificationMappings();
        expect(staged.reminders, [
          {'reminder_id': 'r1', 'notification_id': notificationId},
        ]);
        expect(staged.occurrences, [
          {
            'reminder_id': 'r1',
            'occurrence_at': now.millisecondsSinceEpoch,
            'notification_id': occurrenceId,
          },
        ]);
      });
      await staging.delete(prepared.id);
      expect(await File(path).readAsBytes(), beforeStaging);
      expect((await reminders.getNotificationIds())['r1'], notificationId);
      expect(
        (await reminders.getOccurrenceNotificationIds())[(
          'r1',
          now.millisecondsSinceEpoch,
        )],
        occurrenceId,
      );
    },
  );

  test('rolls back changes across modules and waits before closing', () async {
    await database.initialize();
    await expectLater(
      tasks.withDatabase(
        (db) => db.transaction((txn) async {
          await txn.insert('categories', {'id': 'c1', 'name': 'Work'});
          await txn.insert('tasks', {
            'id': 't1',
            'title': 'Task',
            'created_at': 1,
            'updated_at': 1,
            'is_completed': 0,
            'priority': 'high',
            'category_id': 'c1',
            'repeat_type': 'none',
          });
          throw StateError('rollback');
        }),
      ),
      throwsStateError,
    );
    expect(await categories.getCategories(), isEmpty);
    expect(await tasks.getTasks(), isEmpty);
    final started = Completer<void>();
    final finish = Completer<void>();
    final active = tasks.withDatabase((db) async {
      started.complete();
      await finish.future;
      await db.query('tasks');
    });
    await started.future;
    var closed = false;
    final closing = database.close().then((_) => closed = true);
    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);
    finish.complete();
    await active;
    await closing;
    expect(closed, isTrue);
    expect(await categories.getCategories(), isEmpty);
  });

  test(
    'commits and rolls back a database error across module tables',
    () async {
      await database.initialize();
      await categories.withDatabase(
        (db) => db.transaction((txn) async {
          await txn.insert('categories', {
            'id': 'committed',
            'name': 'Committed',
          });
          await txn.insert('tasks', {
            'id': 't1',
            'title': 'Task',
            'created_at': 1,
            'updated_at': 1,
            'is_completed': 0,
            'priority': 'high',
            'category_id': 'committed',
            'repeat_type': 'none',
          });
        }),
      );
      expect((await categories.getCategories()).single.id, 'committed');
      expect((await tasks.getTasks()).single.categoryId, 'committed');

      await expectLater(
        tasks.withDatabase(
          (db) => db.transaction((txn) async {
            await txn.insert('categories', {
              'id': 'rollback',
              'name': 'Rollback',
            });
            await txn.insert('tasks', {
              'id': 'invalid',
              'title': null,
              'created_at': 1,
              'updated_at': 1,
              'is_completed': 0,
              'priority': 'high',
              'category_id': 'rollback',
              'repeat_type': 'none',
            });
          }),
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect((await categories.getCategories()).map((item) => item.id), [
        'committed',
      ]);
      expect((await tasks.getTasks()).map((item) => item.id), ['t1']);
    },
  );

  test(
    'concurrent reads wait for a shared transaction and started SQL drains',
    () async {
      await database.initialize();
      final inserted = Completer<void>();
      final release = Completer<void>();
      final transaction = tasks.withDatabase(
        (db) => db.transaction((txn) async {
          await txn.insert('categories', {'id': 'c1', 'name': 'Category'});
          inserted.complete();
          await release.future;
          unawaited(
            txn.insert('tasks', {
              'id': 't1',
              'title': 'Task',
              'created_at': 1,
              'updated_at': 1,
              'is_completed': 0,
              'priority': 'high',
              'category_id': 'c1',
              'repeat_type': 'none',
            }),
          );
        }),
      );
      await inserted.future;
      final read = categories.getCategories();
      try {
        final finishedEarly = await Future.any([
          read.then((_) => true),
          Future<bool>.delayed(const Duration(milliseconds: 100), () => false),
        ]);
        expect(finishedEarly, isFalse);
      } finally {
        release.complete();
      }
      await transaction;
      expect((await read).single.id, 'c1');
      expect((await tasks.getTasks()).single.categoryId, 'c1');
    },
  );

  test('maintenance does not block an independent SQLite connection', () async {
    await database.initialize();
    final other = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    final coordinator = SqliteMaintenanceCoordinator.shared;
    await coordinator.enter();
    late Future<List<Category>> pendingRead;
    var readFinished = false;
    try {
      pendingRead = categories.getCategories().then((result) {
        readFinished = true;
        return result;
      });
      await Future<void>.delayed(Duration.zero);
      expect(readFinished, isFalse);
      await other.insert('categories', {'id': 'outside', 'name': 'Outside'});
      expect(await other.query('categories'), hasLength(1));
      expect(readFinished, isFalse);
    } finally {
      await coordinator.exit();
      await other.close();
    }
    expect((await pendingRead).single.id, 'outside');
  });

  test(
    'WAL readers can see the previous state during an exclusive write',
    () async {
      await database.initialize();
      await categories.withDatabase(
        (db) => db.insert('categories', {'id': 'before', 'name': 'Before'}),
      );
      final writer = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final reader = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      var transactionStarted = false;
      try {
        final journal = await writer.rawQuery('PRAGMA journal_mode=WAL');
        expect(journal.single.values.single, 'wal');
        await writer.execute('BEGIN EXCLUSIVE');
        transactionStarted = true;
        await writer.update('categories', {'name': 'After'});
        expect((await reader.query('categories')).single['name'], 'Before');
        await writer.execute('ROLLBACK');
        transactionStarted = false;
        expect((await reader.query('categories')).single['name'], 'Before');
      } finally {
        if (transactionStarted) await writer.execute('ROLLBACK');
        await reader.close();
        await writer.close();
      }
    },
  );

  test(
    'WAL snapshots remain atomic and competing writes are rejected',
    () async {
      await database.initialize();
      await categories.withDatabase(
        (db) => db.insert('categories', {'id': 'c1', 'name': 'Before'}),
      );
      final writer = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final reader = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final competitor = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      var writerStarted = false;
      var readerStarted = false;
      try {
        expect(
          (await writer.rawQuery(
            'PRAGMA journal_mode=WAL',
          )).single.values.single,
          'wal',
        );
        await competitor.execute('PRAGMA busy_timeout=100');
        await reader.execute('BEGIN');
        readerStarted = true;
        expect((await reader.query('categories')).single['name'], 'Before');
        await writer.execute('BEGIN IMMEDIATE');
        writerStarted = true;
        await writer.update('categories', {'name': 'After'});
        await writer.insert('categories', {'id': 'c2', 'name': 'New'});
        expect(await reader.query('categories'), [
          {'id': 'c1', 'name': 'Before'},
        ]);
        await expectLater(
          competitor.insert('categories', {'id': 'c3', 'name': 'Competitor'}),
          throwsA(isA<DatabaseException>()),
        );
        await writer.execute('COMMIT');
        writerStarted = false;
        expect(await reader.query('categories'), [
          {'id': 'c1', 'name': 'Before'},
        ]);
        await reader.execute('COMMIT');
        readerStarted = false;
        expect(await reader.query('categories'), hasLength(2));
        await competitor.insert('categories', {
          'id': 'c3',
          'name': 'Competitor',
        });
        expect(await reader.query('categories'), hasLength(3));
      } finally {
        if (writerStarted) await writer.execute('ROLLBACK');
        if (readerStarted) await reader.execute('ROLLBACK');
        await competitor.close();
        await reader.close();
        await writer.close();
      }
    },
  );

  test(
    'process termination before SQLite commit restores previous rows',
    () async {
      await database.initialize();
      await categories.withDatabase(
        (db) => db.insert('categories', {'id': 'before', 'name': 'Before'}),
      );
      await database.close();
      final marker = File(p.join(directory.path, 'transaction-started'));
      final child = await Process.run(
        Platform.isWindows ? 'dart.bat' : 'dart',
        [
          'run',
          '--offline',
          p.join('test', 'support', 'unified_transaction_crash_worker.dart'),
        ],
        runInShell: Platform.isWindows,
        environment: {
          ...Platform.environment,
          'DART_SUPPRESS_ANALYTICS': 'true',
          'NUVORA_TRANSACTION_DB': path,
          'NUVORA_TRANSACTION_MARKER': marker.path,
        },
      );
      expect(child.exitCode, isNot(0));
      expect(
        await marker.exists(),
        isTrue,
        reason:
            'Worker did not reach transaction\n${child.stdout}\n${child.stderr}',
      );
      expect(await marker.readAsString(), 'transaction-started');
      await database.initialize();
      final restored = await categories.getCategories();
      expect(restored.map((category) => category.id), ['before']);
      expect(restored.single.name, 'Before');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'process termination after commit preserves rows and reconciliation marker',
    () async {
      await database.initialize();
      await categories.withDatabase(
        (db) => db.insert('categories', {'id': 'before', 'name': 'Before'}),
      );
      await database.close();
      final marker = File(p.join(directory.path, 'transaction-committed'));
      final child = await Process.run(
        Platform.isWindows ? 'dart.bat' : 'dart',
        [
          'run',
          '--offline',
          p.join('test', 'support', 'unified_transaction_crash_worker.dart'),
        ],
        runInShell: Platform.isWindows,
        environment: {
          ...Platform.environment,
          'DART_SUPPRESS_ANALYTICS': 'true',
          'NUVORA_TRANSACTION_DB': path,
          'NUVORA_TRANSACTION_MARKER': marker.path,
          'NUVORA_TRANSACTION_MODE': 'after-commit',
        },
      );
      expect(child.exitCode, isNot(0));
      expect(
        await marker.exists(),
        isTrue,
        reason: '${child.stdout}\n${child.stderr}',
      );
      expect(await marker.readAsString(), 'committed');
      await database.initialize();
      expect((await categories.getCategories()).single.id, 'restored');
      expect(
        await tasks.withDatabase(
          (db) => db.query('restore_notification_reconciliation'),
        ),
        [
          {'id': 1, 'previous_ids': '[]', 'previous_occurrences': '[]'},
        ],
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'maintenance transaction rolls back even if a SQL failure is caught',
    () async {
      await database.initialize();
      final coordinator = SqliteMaintenanceCoordinator.shared;
      await coordinator.enter();
      late List<Map<String, Object?>> rows;
      try {
        await expectLater(
          coordinator.run(
            (session) => session.withDatabase(
              categories,
              (db) => db.transaction((transaction) async {
                await transaction.insert('categories', {
                  'id': 'partial',
                  'name': 'Partial',
                });
                try {
                  await transaction.insert('categories', {
                    'id': 'invalid',
                    'name': null,
                  });
                } on DatabaseException {
                  // Maintenance still must fail and roll back.
                }
              }),
            ),
          ),
          throwsA(isA<DatabaseException>()),
        );
      } finally {
        await coordinator.repair((session) async {
          rows = await session.withDatabase(
            categories,
            (db) => db.query('categories'),
          );
        });
        await coordinator.exit();
      }
      expect(rows, isEmpty);
    },
  );

  test(
    'maintenance transaction drains unawaited SQL failures before rollback',
    () async {
      await database.initialize();
      final coordinator = SqliteMaintenanceCoordinator.shared;
      await coordinator.enter();
      late List<Map<String, Object?>> rows;
      try {
        await expectLater(
          coordinator.run(
            (session) => session.withDatabase(
              categories,
              (db) => db.transaction((transaction) async {
                await transaction.insert('categories', {
                  'id': 'partial',
                  'name': 'Partial',
                });
                unawaited(
                  transaction.insert('categories', {
                    'id': 'invalid',
                    'name': null,
                  }),
                );
              }),
            ),
          ),
          throwsA(isA<DatabaseException>()),
        );
      } finally {
        await coordinator.repair((session) async {
          rows = await session.withDatabase(
            categories,
            (db) => db.query('categories'),
          );
        });
        await coordinator.exit();
      }
      expect(rows, isEmpty);
    },
  );

  test('rejects a database with a newer unknown schema version', () async {
    final newer = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(version: NuvoraDatabase.schemaVersion + 1),
    );
    await newer.close();
    await expectLater(database.initialize(), throwsStateError);
    final inspection = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    try {
      expect(await inspection.getVersion(), NuvoraDatabase.schemaVersion + 1);
    } finally {
      await inspection.close();
    }
  });
}
