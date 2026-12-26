import 'dart:async';
import 'dart:io';

import '../../support/sqlite_test_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/database/sqlite_operation_gate.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class _CapturingSchemaDataSource extends SqliteDatasourceBase {
  _CapturingSchemaDataSource({this.failOnCreate = false})
    : super(
        databasePath: failOnCreate
            ? 'file:scoped_schema_failure?mode=memory&cache=shared'
            : 'file:scoped_schema?mode=memory&cache=shared',
      );

  final bool failOnCreate;
  final started = Completer<void>();
  final finish = Completer<void>();
  late SqliteSchemaExecutor schema;

  @override
  String get databaseName => 'scoped_schema.db';

  @override
  int get databaseVersion => 1;

  @override
  String get tableName => 'items';

  @override
  Future<void> onCreateSchema(SqliteSchemaExecutor db, int version) async {
    schema = db;
    await db.execute('CREATE TABLE items (id INTEGER PRIMARY KEY)');
    if (failOnCreate) {
      unawaited(
        db
            .execute('INSERT INTO missing_table (id) VALUES (1)')
            .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
      return;
    }
    started.complete();
    await finish.future;
  }

  @override
  Future<void> onUpgradeSchema(
    SqliteSchemaExecutor db,
    int oldVersion,
    int newVersion,
  ) async {}
}

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'drains concurrent operations and blocks new ones until release',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final started = Completer<void>();
      final finish = Completer<void>();
      var startedCount = 0;
      Future<void> active() => gate.run(() async {
        if (++startedCount == 2) started.complete();
        await finish.future;
      });

      final first = active();
      final second = active();
      await started.future;
      expect(gate.activeOperations, 2);

      final maintenance = gate.enterMaintenance();
      expect(gate.state, SqliteGateState.enteringMaintenance);
      var ran = false;
      final queued = gate.run(() async => ran = true);
      await Future<void>.delayed(Duration.zero);
      expect(ran, isFalse);
      expect(gate.activeOperations, 2);

      finish.complete();
      await Future.wait([first, second]);
      final lease = await maintenance;
      expect(gate.state, SqliteGateState.maintenance);
      expect(gate.activeOperations, 0);
      expect(ran, isFalse);
      await lease.release();
      await queued;
      expect(ran, isTrue);
      expect(gate.state, SqliteGateState.idle);
      await expectLater(lease.release(), throwsStateError);
    },
  );

  test(
    'a timed-out waiter does not release the active maintenance request',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final started = Completer<void>();
      final finish = Completer<void>();
      final active = gate.run(() async {
        started.complete();
        await finish.future;
      });
      await started.future;
      final pending = gate.enterMaintenance();
      final maintenance = pending.timeout(const Duration(milliseconds: 20));
      final concurrent = gate.enterMaintenance();
      await expectLater(concurrent, throwsStateError);
      var ran = false;
      final queued = gate.run(() async => ran = true);
      await expectLater(maintenance, throwsA(isA<TimeoutException>()));
      expect(ran, isFalse);
      expect(gate.state, SqliteGateState.enteringMaintenance);
      expect(gate.activeOperations, 1);
      finish.complete();
      await active;
      expect(gate.activeOperations, 0);
      final lease = await pending;
      expect(ran, isFalse);
      await lease.release();
      await queued;
      expect(ran, isTrue);
    },
  );

  test(
    'nested operations drain without deadlock and errors release activity',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final started = Completer<void>();
      final proceed = Completer<void>();
      final operation = gate.run(() async {
        started.complete();
        await proceed.future;
        return gate.run(() async => 42);
      });
      await started.future;
      final maintenance = gate.enterMaintenance();
      proceed.complete();
      expect(await operation, 42);
      final lease = await maintenance;
      expect(gate.activeOperations, 0);
      await lease.release();

      await expectLater(
        gate.run<void>(() async => throw StateError('operation failed')),
        throwsStateError,
      );
      expect(gate.activeOperations, 0);
      await expectLater(
        gate.run(() => gate.enterMaintenance()),
        throwsStateError,
      );
      final second = await gate.enterMaintenance();
      await second.release();
    },
  );

  test('parent remains leased until a detached descendant finishes', () async {
    final gate = SqliteOperationGate.forTesting();
    final started = Completer<void>();
    final startNested = Completer<void>();
    final nestedStarted = Completer<void>();
    final finish = Completer<void>();
    var parentCompleted = false;
    final parent = gate
        .run(() async {
          unawaited(
            gate.run(() async {
              started.complete();
              await startNested.future;
              await gate.run(() async {
                nestedStarted.complete();
                await finish.future;
              });
            }),
          );
        })
        .then((_) => parentCompleted = true);
    await started.future;
    final maintenance = gate.enterMaintenance();
    expect(gate.activeOperations, 2);
    expect(parentCompleted, isFalse);
    expect(gate.state, SqliteGateState.enteringMaintenance);
    startNested.complete();
    await nestedStarted.future;
    expect(gate.activeOperations, 3);
    finish.complete();
    await parent;
    final lease = await maintenance;
    expect(parentCompleted, isTrue);
    expect(gate.activeOperations, 0);
    await lease.release();
  });

  test('a failed parent still drains its active descendant', () async {
    final gate = SqliteOperationGate.forTesting();
    final started = Completer<void>();
    final finish = Completer<void>();
    var parentCompleted = false;
    final parent = gate.run<void>(() async {
      unawaited(
        gate.run(() async {
          started.complete();
          await finish.future;
        }),
      );
      throw StateError('parent interrupted');
    });
    final failure = expectLater(parent, throwsStateError).then((_) {
      parentCompleted = true;
    });
    await started.future;
    final maintenance = gate.enterMaintenance();
    expect(parentCompleted, isFalse);
    expect(gate.activeOperations, 2);
    finish.complete();
    await failure;
    final lease = await maintenance;
    expect(gate.activeOperations, 0);
    await lease.release();
  });

  test(
    'a failing descendant drains without releasing its parent early',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final started = Completer<void>();
      final finish = Completer<void>();
      late Future<void> child;
      final parent = gate.run(() async {
        child = gate.run(() async {
          started.complete();
          await finish.future;
          throw StateError('child failed');
        });
        unawaited(
          child.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
        );
      });
      await started.future;
      final maintenance = gate.enterMaintenance();
      expect(gate.activeOperations, 2);
      finish.complete();
      await expectLater(child, throwsStateError);
      await parent;
      final lease = await maintenance;
      expect(gate.activeOperations, 0);
      await lease.release();
    },
  );

  test('maintenance release drains execution and expires the lease', () async {
    final gate = SqliteOperationGate.forTesting();
    final lease = await gate.enterMaintenance();
    final started = Completer<void>();
    final finish = Completer<void>();
    final operation = lease.runExclusive(() async {
      started.complete();
      await finish.future;
    });
    await started.future;
    final release = lease.release();
    expect(gate.state, SqliteGateState.maintenance);
    await expectLater(lease.release(), throwsStateError);
    await expectLater(lease.runExclusive(() async {}), throwsStateError);
    var ran = false;
    final queued = gate.run(() async => ran = true);
    expect(ran, isFalse);
    finish.complete();
    await operation;
    await release;
    await queued;
    expect(ran, isTrue);
    await expectLater(lease.release(), throwsStateError);
    await expectLater(lease.runExclusive(() async {}), throwsStateError);
  });

  test('maintenance cannot release itself from its own callback', () async {
    final gate = SqliteOperationGate.forTesting();
    final lease = await gate.enterMaintenance();
    await lease.runExclusive(() async {
      await expectLater(lease.release(), throwsStateError);
    });
    await lease.release();
  });

  test(
    'unregistered child is not tracked but later gate entry waits',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final childStarted = Completer<void>();
      final continueChild = Completer<void>();
      final reachedGate = Completer<void>();
      final childFinished = Completer<void>();
      var protectedOperationRan = false;
      await gate.run(() async {
        unawaited(() async {
          childStarted.complete();
          await continueChild.future;
          reachedGate.complete();
          await gate.run(() async => protectedOperationRan = true);
          childFinished.complete();
        }());
        await childStarted.future;
      });

      expect(gate.activeOperations, 0);
      expect(childFinished.isCompleted, isFalse);
      final lease = await gate.enterMaintenance();
      continueChild.complete();
      await reachedGate.future;
      expect(protectedOperationRan, isFalse);
      expect(childFinished.isCompleted, isFalse);
      await lease.release();
      await childFinished.future;
      expect(protectedOperationRan, isTrue);
    },
  );

  test(
    'a detached callback cannot reuse a completed operation context',
    () async {
      final gate = SqliteOperationGate.forTesting();
      final trigger = Completer<void>();
      final callbackDone = Completer<void>();
      var ran = false;
      await gate.run(() async {
        trigger.future.then((_) async {
          await gate.run(() async => ran = true);
          callbackDone.complete();
        });
      });
      final lease = await gate.enterMaintenance();
      trigger.complete();
      await Future<void>.delayed(Duration.zero);
      expect(ran, isFalse);
      await lease.release();
      await callbackDone.future;
      expect(ran, isTrue);
    },
  );

  test('expired nested context still recognizes an active ancestor', () async {
    final gate = SqliteOperationGate.forTesting();
    final childFinished = Completer<void>();
    final trigger = Completer<void>();
    late Future<void> callback;
    final parent = gate.run(() async {
      await gate.run(() async {
        callback = trigger.future.then((_) async {
          await expectLater(gate.enterMaintenance(), throwsStateError);
          await gate.run(() async {});
        });
      });
      childFinished.complete();
      await callback;
    });
    await childFinished.future;
    final maintenance = gate.enterMaintenance();
    trigger.complete();
    await parent;
    final lease = await maintenance;
    expect(gate.activeOperations, 0);
    await lease.release();
  });

  test(
    'all six datasources use the shared gate and wait through maintenance',
    () async {
      final gate = SqliteOperationGate.shared;
      expect(gate.state, SqliteGateState.idle);
      String memory(String name) => 'file:gate_$name?mode=memory&cache=shared';
      final tasks = SQLiteTaskDataSource(databasePath: memory('tasks'));
      final categories = SQLiteCategoryDataSource(
        databasePath: memory('categories'),
      );
      final notes = SQLiteNoteDataSource(databasePath: memory('notes'));
      final reminders = SQLiteReminderDataSource(
        databasePath: memory('reminders'),
      );
      final settings = SQLiteSettingsLocalDataSource(
        databasePath: memory('settings'),
      );
      final analytics = SQLiteAnalyticsSnapshotDataSource(
        databasePath: memory('analytics'),
      );
      final sources = [
        tasks,
        categories,
        notes,
        reminders,
        settings,
        analytics,
      ];
      addTearDown(() async {
        for (final source in sources) {
          await (await source.db).close();
        }
      });
      expect(
        sources.every((source) => identical(source.operationGate, gate)),
        isTrue,
      );

      final now = DateTime.utc(2025, 1, 1);
      final lease = await gate.enterMaintenance();
      var completed = 0;
      final operations = [
        tasks.getTasks(),
        categories.getCategories(),
        notes.getNotes(),
        reminders.getReminders(),
        settings.getSettings(),
        analytics.getHistory(),
        categories.createCategory(const Category(id: 'c', name: 'Category')),
        tasks.createTask(
          Task(
            id: 't',
            title: 'Task',
            createdAt: now,
            isCompleted: false,
            priority: Priority.medium,
            repeatType: RepeatType.weekly,
          ),
        ),
        notes.createNote(
          Note(
            id: 'n',
            title: 'Note',
            content: 'Content',
            createdAt: now,
            isPinned: false,
          ),
        ),
        reminders.createReminder(
          Reminder(
            id: 'r',
            title: 'Reminder',
            scheduledAt: now,
            type: ReminderType.task,
            isActive: true,
            createdAt: now,
          ),
        ),
        settings.saveSettings(const UserSettings(language: 'es')),
        analytics.insertIfAbsent(
          InsightsSnapshot(
            id: '2025-01-01',
            periodDate: '2025-01-01',
            capturedAt: now,
            metricsSchemaVersion: 2,
            totalTasks: 1,
            completedTasks: 0,
            pendingTasks: 1,
            completionRate: 0,
            productivityScore: 0,
            completedThisWeek: 0,
            createdNotesThisWeek: 0,
            weeklyProductivity: 0,
            totalNotes: 1,
            totalReminders: 1,
            activeReminders: 1,
            inactiveReminders: 0,
          ),
        ),
      ].map((future) => future.then((_) => completed++)).toList();
      await Future<void>.delayed(Duration.zero);
      expect(completed, 0);
      expect(gate.activeOperations, 0);
      await lease.release();
      await Future.wait(operations);
      expect(completed, 12);
      expect((await tasks.getTasks()).single.id, 't');
      expect((await categories.getCategories()).single.id, 'c');
      expect((await notes.getNotes()).single.id, 'n');
      expect((await reminders.getReminders()).single.id, 'r');
      expect((await settings.getSettings()).language, 'es');
      expect((await analytics.getHistory()).single.id, '2025-01-01');
    },
  );

  test('datasources reject arbitrary database factories', () {
    expect(
      () => SQLiteTaskDataSource(databaseFactory: databaseFactoryFfiNoIsolate),
      throwsArgumentError,
    );
  });

  test('FFI transaction and batch remain active until commit', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:gate_transaction?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    final started = Completer<void>();
    final proceed = Completer<void>();
    final transaction = source.withDatabase(
      (database) => database.transaction((txn) async {
        final batch = txn.batch();
        batch.insert('tasks', {
          'id': 'batch-task',
          'title': 'Batch task',
          'created_at': 1,
          'updated_at': 1,
          'is_completed': 0,
          'priority': 'medium',
          'repeat_type': 'none',
        });

        await batch.commit();
        started.complete();
        await proceed.future;
      }),
    );
    await started.future;
    final maintenance = gate.enterMaintenance();
    expect(gate.state, SqliteGateState.enteringMaintenance);
    final read = source.getTasks();
    proceed.complete();
    await transaction;
    final lease = await maintenance;
    expect(gate.state, SqliteGateState.maintenance);
    await lease.release();
    expect((await read).single.id, 'batch-task');

    await expectLater(
      source.withDatabase(
        (database) => database.transaction<void>((txn) async {
          await txn.delete('tasks');
          throw StateError('rollback transaction');
        }),
      ),
      throwsStateError,
    );
    expect((await source.getTasks()).single.id, 'batch-task');
    expect(gate.activeOperations, 0);
  });

  test('queued Settings updates resume in order after maintenance', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteSettingsLocalDataSource(
      databasePath: 'file:gate_settings_queue?mode=memory&cache=shared',
    );
    final container = ProviderContainer(
      overrides: [settingsLocalDataSourceProvider.overrideWithValue(source)],
    );
    addTearDown(() async {
      container.dispose();
      await (await source.db).close();
    });
    await container.read(settingsControllerProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);
    final lease = await gate.enterMaintenance();
    final first = controller.saveSettings(const UserSettings(language: 'en'));
    final second = controller.saveSettings(const UserSettings(language: 'es'));
    await Future<void>.delayed(Duration.zero);
    expect(gate.activeOperations, 0);
    await lease.release();
    await Future.wait([first, second]);
    expect((await source.getSettings()).language, 'es');
    expect(gate.activeOperations, 0);
  });

  test('Settings listeners run after the settings lease ends', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteSettingsLocalDataSource(
      databasePath: 'file:gate_settings_listener?mode=memory&cache=shared',
    );
    final container = ProviderContainer(
      overrides: [settingsLocalDataSourceProvider.overrideWithValue(source)],
    );
    addTearDown(() async {
      container.dispose();
      await (await source.db).close();
    });
    await container.read(settingsControllerProvider.future);
    final started = Completer<void>();
    final resume = Completer<void>();
    final reachingDatabase = Completer<void>();
    final finished = Completer<void>();
    var startedInsideGate = false;
    container.listen(settingsControllerProvider, (previous, next) {
      if (previous?.valueOrNull?.notificationsEnabled == true &&
          next.valueOrNull?.notificationsEnabled == false) {
        startedInsideGate = gate.activeOperations != 0;
        unawaited(() async {
          started.complete();
          await resume.future;
          reachingDatabase.complete();
          await source.getSettings();
          finished.complete();
        }());
      }
    });
    await container
        .read(settingsControllerProvider.notifier)
        .saveSettings(const UserSettings(notificationsEnabled: false));
    await started.future;
    expect(startedInsideGate, isFalse);
    expect(gate.activeOperations, 0);
    final lease = await gate.enterMaintenance();
    resume.complete();
    await reachingDatabase.future;
    expect(finished.isCompleted, isFalse);
    await lease.release();
    await finished.future;
  });

  test('escaped operation and transaction capabilities expire', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:gate_raw_access?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    expect(() => (source as dynamic).db, throwsNoSuchMethodError);
    late SqliteScopedDatabase escapedDatabase;
    late SqliteScopedTransaction escapedTransaction;
    late SqliteScopedBatch escapedBatch;
    await source.withDatabase((database) async {
      escapedDatabase = database;
      await database.transaction((transaction) async {
        escapedTransaction = transaction;
        escapedBatch = transaction.batch();
      });
      await expectLater(escapedTransaction.query('tasks'), throwsStateError);
    });
    expect(escapedDatabase, isNot(isA<DatabaseExecutor>()));
    expect(escapedTransaction, isNot(isA<Transaction>()));
    expect(escapedBatch, isNot(isA<Batch>()));
    final lease = await gate.enterMaintenance();
    await expectLater(escapedDatabase.query('tasks'), throwsStateError);
    await expectLater(escapedTransaction.query('tasks'), throwsStateError);
    expect(() => escapedBatch.insert('tasks', {}), throwsStateError);
    await expectLater(escapedBatch.commit(), throwsStateError);
    expect(gate.activeOperations, 0);
    await lease.release();
  });

  test('active SQL capabilities reject use from an unrelated zone', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:gate_foreign_sql_zone?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    final started = Completer<void>();
    final finish = Completer<void>();
    late SqliteScopedDatabase escapedDatabase;
    late SqliteScopedTransaction escapedTransaction;
    late SqliteScopedBatch escapedBatch;
    final operation = source.withDatabase((database) async {
      escapedDatabase = database;
      await database.transaction((transaction) async {
        escapedTransaction = transaction;
        escapedBatch = transaction.batch();
        started.complete();
        await finish.future;
        expect(await transaction.query('tasks'), isEmpty);
      });
    });
    await started.future;
    await expectLater(escapedDatabase.query('tasks'), throwsStateError);
    await expectLater(escapedTransaction.query('tasks'), throwsStateError);
    expect(() => escapedBatch.insert('tasks', {}), throwsStateError);
    await expectLater(escapedBatch.commit(), throwsStateError);

    final maintenance = gate.enterMaintenance();
    expect(gate.state, SqliteGateState.enteringMaintenance);
    finish.complete();
    await operation;
    final lease = await maintenance;
    await lease.release();
  });

  test('active maintenance SQL scope rejects an unrelated zone', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final source = SQLiteTaskDataSource(
      databasePath:
          'file:maintenance_foreign_sql_zone?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    await source.getTasks();
    await coordinator.enter();
    final started = Completer<void>();
    final finish = Completer<void>();
    late SqliteScopedDatabase escaped;
    final maintenance = coordinator.run((session) async {
      await session.withDatabase(source, (database) async {
        escaped = database;
        started.complete();
        await finish.future;
        expect(await database.query('tasks'), isEmpty);
      });
    });
    await started.future;
    await expectLater(escaped.query('tasks'), throwsStateError);
    finish.complete();
    await maintenance;
    await coordinator.exit();
  });

  test(
    'schema capabilities are scoped and expire before maintenance',
    () async {
      final gate = SqliteOperationGate.shared;
      final source = _CapturingSchemaDataSource();
      addTearDown(() async => (await source.db).close());
      final operation = source.withDatabase(
        (database) => database.query('items'),
      );
      await source.started.future;
      expect(source.schema, isNot(isA<DatabaseExecutor>()));
      await expectLater(
        source.schema.execute('INSERT INTO items (id) VALUES (1)'),
        throwsStateError,
      );
      final maintenance = gate.enterMaintenance();
      expect(gate.state, SqliteGateState.enteringMaintenance);
      source.finish.complete();
      expect(await operation, isEmpty);
      final lease = await maintenance;
      await expectLater(
        source.schema.execute('INSERT INTO items (id) VALUES (1)'),
        throwsStateError,
      );
      await lease.release();
    },
  );

  test(
    'unawaited schema SQL errors fail opening and release the gate',
    () async {
      final gate = SqliteOperationGate.shared;
      final source = _CapturingSchemaDataSource(failOnCreate: true);
      await expectLater(
        source.withDatabase((database) => database.query('items')),
        throwsA(isA<DatabaseException>()),
      );
      expect(gate.activeOperations, 0);
      final lease = await gate.enterMaintenance();
      await lease.release();
    },
  );

  test('unawaited transaction drains before maintenance is granted', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:gate_unawaited_txn?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    final started = Completer<void>();
    final callbackReturned = Completer<void>();
    final proceed = Completer<void>();
    final operation = source.withDatabase((database) async {
      unawaited(
        database.transaction((txn) async {
          started.complete();
          await proceed.future;
          await txn.insert('tasks', {
            'id': 'detached',
            'title': 'Detached',
            'created_at': 1,
            'updated_at': 1,
            'is_completed': 0,
            'priority': 'medium',
            'repeat_type': 'none',
          });
        }),
      );
      await started.future;
      callbackReturned.complete();
    });
    await callbackReturned.future;
    await Future<void>.delayed(Duration.zero);
    final maintenance = gate.enterMaintenance();
    expect(gate.state, SqliteGateState.enteringMaintenance);
    expect(gate.activeOperations, 1);
    proceed.complete();
    await operation;
    final lease = await maintenance;
    expect(gate.activeOperations, 0);
    await lease.release();
    expect((await source.getTasks()).single.id, 'detached');
  });

  test('detached callback cannot use a completed SQL scope', () async {
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:gate_detached_sql?mode=memory&cache=shared',
    );
    addTearDown(() async => (await source.db).close());
    await source.createTask(
      Task(
        id: 'preserved',
        title: 'Preserved',
        createdAt: DateTime.utc(2025),
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.weekly,
      ),
    );
    final trigger = Completer<void>();
    final result = Completer<Object>();
    await source.withDatabase((database) async {
      unawaited(
        trigger.future.then((_) async {
          try {
            await database.delete('tasks');
            result.complete('unexpected success');
          } on StateError catch (error) {
            result.complete(error);
          }
        }),
      );
    });
    final lease = await gate.enterMaintenance();
    trigger.complete();
    expect(await result.future, isA<StateError>());
    expect(gate.activeOperations, 0);
    await lease.release();
    expect((await source.getTasks()).single.id, 'preserved');
  });

  test('an independently opened FFI connection bypasses the gate', () async {
    final gate = SqliteOperationGate.shared;
    final directory = await Directory.systemTemp.createTemp('nuvora_gate_');
    final path = p.join(directory.path, 'tasks.db');
    final source = SQLiteTaskDataSource(databasePath: path);
    final owned = await source.db;
    final raw = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(() async {
      await raw.close();
      await owned.close();
      await databaseFactoryFfi.deleteDatabase(path);
      await directory.delete();
    });
    expect(identical(raw, owned), isFalse);
    final lease = await gate.enterMaintenance();
    try {
      await raw.insert('tasks', {
        'id': 'outside',
        'title': 'Outside',
        'created_at': 1,
        'updated_at': 1,
        'is_completed': 0,
        'priority': 'medium',
        'repeat_type': 'none',
      });
      expect(gate.activeOperations, 0);
    } finally {
      await lease.release();
    }
    expect((await source.getTasks()).single.id, 'outside');
  });

  test('coordinator drains and protects all six open datasources', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    String memory(String name) =>
        'file:maintenance_$name?mode=memory&cache=shared';
    final sources = <SqliteDatasourceBase>[
      SQLiteTaskDataSource(databasePath: memory('tasks')),
      SQLiteCategoryDataSource(databasePath: memory('categories')),
      SQLiteNoteDataSource(databasePath: memory('notes')),
      SQLiteReminderDataSource(databasePath: memory('reminders')),
      SQLiteSettingsLocalDataSource(databasePath: memory('settings')),
      SQLiteAnalyticsSnapshotDataSource(databasePath: memory('analytics')),
    ];
    for (final source in sources) {
      await source.withDatabase((db) => db.query(source.tableName, limit: 1));
    }
    addTearDown(() async {
      for (final source in sources) {
        await (await source.db).close();
      }
    });

    final started = Completer<void>();
    final proceed = Completer<void>();
    final active = sources.first.withDatabase((db) async {
      started.complete();
      await proceed.future;
      await SqliteOperationGate.shared.run(
        () => db.query(sources.first.tableName, limit: 1),
      );
    });
    await started.future;
    final entering = coordinator.enter();
    expect(coordinator.state, SqliteMaintenanceState.enteringMaintenance);
    await expectLater(coordinator.enter(), throwsStateError);
    var completed = 0;
    final queued = <Future<void>>[];
    for (final source in sources) {
      queued.add(
        source.withDatabase((db) => db.query(source.tableName, limit: 1)).then((
          _,
        ) {
          completed++;
        }),
      );
      queued.add(
        source
            .withDatabase((db) => db.delete(source.tableName, where: '1 = 0'))
            .then((_) {
              completed++;
            }),
      );
    }
    await Future<void>.delayed(Duration.zero);
    expect(completed, 0);
    proceed.complete();
    await active;
    await entering;
    expect(coordinator.state, SqliteMaintenanceState.maintenance);
    await coordinator.run((session) async {
      for (final source in sources) {
        final rows = await session.withDatabase(
          source,
          (db) => db.query(source.tableName, limit: 1),
        );
        expect(rows.length, lessThanOrEqualTo(1));
      }
    });
    expect(completed, 0);
    await coordinator.exit();
    await expectLater(coordinator.exit(), throwsStateError);
    await Future.wait(queued);
    expect(completed, 12);
    expect(coordinator.state, SqliteMaintenanceState.idle);
  });

  test(
    'coordinator timeout retains the gate until explicit recovery',
    () async {
      final coordinator = SqliteMaintenanceCoordinator.shared;
      final gate = SqliteOperationGate.shared;
      final started = Completer<void>();
      final proceed = Completer<void>();
      final active = gate.run(() async {
        started.complete();
        await proceed.future;
        await expectLater(coordinator.recover(), throwsStateError);
      });
      await started.future;
      final enter = coordinator.enter(
        timeout: const Duration(milliseconds: 20),
      );
      var ran = false;
      final queued = gate.run(() async => ran = true);
      await expectLater(enter, throwsA(isA<TimeoutException>()));
      expect(coordinator.state, SqliteMaintenanceState.failed);
      expect(gate.state, SqliteGateState.enteringMaintenance);
      await expectLater(coordinator.exit(), throwsStateError);
      await Future<void>.delayed(Duration.zero);
      expect(ran, isFalse);
      proceed.complete();
      await active;
      await Future<void>.delayed(Duration.zero);
      expect(gate.state, SqliteGateState.maintenance);
      expect(ran, isFalse);
      await coordinator.recover();
      expect(coordinator.state, SqliteMaintenanceState.maintenance);
      expect(ran, isFalse);
      await coordinator.exit();
      await queued;
      expect(ran, isTrue);
    },
  );

  test(
    'timeout keeps maintenance blocked while a descendant remains',
    () async {
      final gate = SqliteOperationGate.shared;
      final coordinator = SqliteMaintenanceCoordinator.shared;
      final started = Completer<void>();
      final finish = Completer<void>();
      final parent = gate.run(() async {
        unawaited(
          gate.run(() async {
            started.complete();
            await finish.future;
          }),
        );
      });
      await started.future;
      final entering = coordinator.enter(timeout: Duration.zero);
      final queuedStarted = Completer<void>();
      final queued = gate.run(() async => queuedStarted.complete());
      await expectLater(entering, throwsA(isA<TimeoutException>()));
      expect(gate.activeOperations, 2);
      expect(gate.state, SqliteGateState.enteringMaintenance);
      expect(queuedStarted.isCompleted, isFalse);
      final recovering = coordinator.recover();
      expect(coordinator.state, SqliteMaintenanceState.enteringMaintenance);
      finish.complete();
      await parent;
      await recovering;
      expect(gate.activeOperations, 0);
      expect(queuedStarted.isCompleted, isFalse);
      await coordinator.exit();
      await queued;
      expect(queuedStarted.isCompleted, isTrue);
    },
  );

  test(
    'maintenance transactions, batches, rollback and error recovery',
    () async {
      final coordinator = SqliteMaintenanceCoordinator.shared;
      final source = SQLiteTaskDataSource(
        databasePath: 'file:maintenance_txn?mode=memory&cache=shared',
      );
      await source.getTasks();
      addTearDown(() async => (await source.db).close());
      await coordinator.enter();
      await coordinator.run(
        (session) => session.withDatabase(source, (db) {
          return db.transaction((transaction) async {
            final batch = transaction.batch();
            batch.insert('tasks', {
              'id': 'maintenance',
              'title': 'Maintenance',
              'created_at': 1,
              'updated_at': 1,
              'is_completed': 0,
              'priority': 'medium',
              'repeat_type': 'none',
            });
            await batch.commit();
          });
        }),
      );
      await expectLater(
        coordinator.run(
          (session) => session.withDatabase(
            source,
            (db) => db.transaction<void>((txn) async {
              await txn.delete('tasks');
              throw StateError('rollback');
            }),
          ),
        ),
        throwsStateError,
      );
      expect(coordinator.state, SqliteMaintenanceState.failed);
      expect(coordinator.failure, isA<StateError>());
      await expectLater(coordinator.exit(), throwsStateError);
      var ran = false;
      final queued = source.getTasks().then((value) {
        ran = true;
        return value;
      });
      await Future<void>.delayed(Duration.zero);
      expect(ran, isFalse);
      await expectLater(coordinator.recover(), throwsStateError);
      await expectLater(
        coordinator.repair<void>(
          (_) async => throw StateError('repair failed'),
        ),
        throwsStateError,
      );
      expect(coordinator.state, SqliteMaintenanceState.failed);
      expect(ran, isFalse);
      final rows = await coordinator.repair(
        (session) => session.withDatabase(source, (db) => db.query('tasks')),
      );
      expect(rows.single['id'], 'maintenance');
      await coordinator.exit();
      expect((await queued).single.id, 'maintenance');
    },
  );

  test('maintenance drains detached SQL and expires every scope', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:maintenance_detached?mode=memory&cache=shared',
    );
    await source.getTasks();
    addTearDown(() async => (await source.db).close());
    await coordinator.enter();
    final started = Completer<void>();
    final proceed = Completer<void>();
    late SqliteMaintenanceSession escapedSession;
    late SqliteScopedDatabase escapedDatabase;
    late SqliteScopedTransaction escapedTransaction;
    late SqliteScopedBatch escapedBatch;
    final operation = coordinator.run((session) async {
      escapedSession = session;
      unawaited(
        session.withDatabase(source, (db) async {
          escapedDatabase = db;
          unawaited(
            db.transaction((txn) async {
              escapedTransaction = txn;
              escapedBatch = txn.batch();
              started.complete();
              await proceed.future;
              await txn.query('tasks');
            }),
          );
          await started.future;
        }),
      );
      await started.future;
    });
    await started.future;
    await Future<void>.delayed(Duration.zero);
    final exiting = coordinator.exit();
    expect(coordinator.state, SqliteMaintenanceState.maintenance);
    await expectLater(coordinator.exit(), throwsStateError);
    await expectLater(coordinator.run((_) async {}), throwsStateError);
    expect(
      () => escapedSession.withDatabase(source, (db) async {}),
      throwsStateError,
    );
    await expectLater(escapedDatabase.query('tasks'), throwsStateError);
    proceed.complete();
    await operation;
    await expectLater(escapedTransaction.query('tasks'), throwsStateError);
    expect(() => escapedBatch.insert('tasks', {}), throwsStateError);
    await exiting;
  });

  test('failed maintenance does not release a pending exit', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    await coordinator.enter();
    final started = Completer<void>();
    final interrupted = Completer<void>();
    final operation = coordinator.run((_) async {
      await expectLater(coordinator.exit(), throwsStateError);
      started.complete();
      await interrupted.future;
    });
    final operationFailure = expectLater(operation, throwsStateError);
    await started.future;
    final exit = coordinator.exit();
    final exitFailure = expectLater(exit, throwsStateError);
    var ran = false;
    final queued = SqliteOperationGate.shared.run(() async => ran = true);
    interrupted.completeError(StateError('interrupted'));
    await operationFailure;
    await exitFailure;
    expect(coordinator.state, SqliteMaintenanceState.failed);
    expect(ran, isFalse);
    await coordinator.repair((_) async {});
    await coordinator.exit();
    await queued;
    expect(ran, isTrue);
  });

  test('detached SQL errors fail maintenance even when not awaited', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:maintenance_detached_error?mode=memory&cache=shared',
    );
    await source.getTasks();
    addTearDown(() async => (await source.db).close());
    await coordinator.enter();
    await expectLater(
      coordinator.run(
        (session) => session.withDatabase(source, (db) async {
          unawaited(db.query('table_that_does_not_exist'));
        }),
      ),
      throwsA(isA<DatabaseException>()),
    );
    expect(coordinator.state, SqliteMaintenanceState.failed);
    await expectLater(coordinator.exit(), throwsStateError);
    await coordinator.repair((_) async {});
    await coordinator.exit();
  });

  test(
    'normal and maintenance scopes do not expose raw transaction control',
    () async {
      final coordinator = SqliteMaintenanceCoordinator.shared;
      final source = SQLiteTaskDataSource(
        databasePath: 'file:maintenance_raw_sql?mode=memory&cache=shared',
      );
      await source.getTasks();
      addTearDown(() async => (await source.db).close());
      await source.withDatabase((db) async {
        expect(
          () => (db as dynamic).rawQuery('BEGIN TRANSACTION'),
          throwsNoSuchMethodError,
        );
      });
      await coordinator.enter();
      await expectLater(
        coordinator.run(
          (session) => session.withDatabase(source, (db) async {
            (db as dynamic).rawQuery('BEGIN TRANSACTION');
          }),
        ),
        throwsNoSuchMethodError,
      );
      expect(coordinator.state, SqliteMaintenanceState.failed);
      await coordinator.repair((_) async {});
      await coordinator.exit();
      expect(await source.getTasks(), isEmpty);
    },
  );

  test('a session cannot be used from an unrelated zone', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:maintenance_foreign_zone?mode=memory&cache=shared',
    );
    await source.getTasks();
    addTearDown(() async => (await source.db).close());
    await coordinator.enter();
    await expectLater(
      coordinator.run((session) async {
        expect(
          () => Zone.root.run(
            () => session.withDatabase(source, (db) => db.query('tasks')),
          ),
          throwsStateError,
        );
      }),
      throwsStateError,
    );
    expect(coordinator.state, SqliteMaintenanceState.failed);
    await coordinator.repair((_) async {});
    await coordinator.exit();
  });

  test('maintenance rejects normal and nested database access', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final gate = SqliteOperationGate.shared;
    final source = SQLiteTaskDataSource(
      databasePath: 'file:maintenance_nested?mode=memory&cache=shared',
    );
    await source.getTasks();
    addTearDown(() async => (await source.db).close());
    await expectLater(gate.run(() => coordinator.enter()), throwsStateError);
    expect(coordinator.state, SqliteMaintenanceState.idle);
    await coordinator.enter();
    await expectLater(
      coordinator.run((session) async {
        await expectLater(source.getTasks(), throwsStateError);
        await expectLater(
          session.withDatabase(source, (db) async {
            expect(
              () => session.withDatabase(source, (_) async {}),
              throwsStateError,
            );
          }),
          completes,
        );
      }),
      throwsStateError,
    );
    expect(coordinator.state, SqliteMaintenanceState.failed);
    await coordinator.repair((_) async {});
    await coordinator.exit();
    expect(await source.getTasks(), isEmpty);
  });

  test(
    'maintenance never opens a datasource that was not already open',
    () async {
      final coordinator = SqliteMaintenanceCoordinator.shared;
      final directory = await Directory.systemTemp.createTemp('maintenance_');
      final file = File(p.join(directory.path, 'unopened.db'));
      final source = SQLiteTaskDataSource(databasePath: file.path);
      addTearDown(() => directory.delete());
      await coordinator.enter();
      await expectLater(
        coordinator.run((session) async {
          session.withDatabase(source, (_) async {});
        }),
        throwsStateError,
      );
      expect(coordinator.state, SqliteMaintenanceState.failed);
      expect(await file.exists(), isFalse);
      await coordinator.repair((_) async {});
      await coordinator.exit();
    },
  );

  test('business datasource methods do not use the legacy getter directly', () {
    final features = Directory(p.join('lib', 'features'));
    final directGetter = RegExp(r'\bawait\s+db\s*;|\(\s*await\s+db\s*\)');
    final offenders = <String>[];
    for (final entry in features.listSync(recursive: true)) {
      if (entry is File &&
          p.basename(entry.path).startsWith('sqlite_') &&
          entry.path.endsWith('.dart')) {
        if (directGetter.hasMatch(entry.readAsStringSync())) {
          offenders.add(entry.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('production code opens SQLite only through database infrastructure', () {
    final permitted = {
      p.normalize(
        p.join('lib', 'core', 'database', 'sqlite_datasource_base.dart'),
      ),
      p.normalize(
        p.join('lib', 'core', 'database', 'database_factory_resolver.dart'),
      ),
      p.normalize(p.join('lib', 'core', 'database', 'nuvora_database.dart')),
      p.normalize(
        p.join(
          'lib',
          'features',
          'settings',
          'application',
          'backup_restore_staging_service.dart',
        ),
      ),
    };
    final directFactory = RegExp(
      r'\b(?:openDatabase|openReadOnlyDatabase|databaseFactory|databaseFactoryFfi|sqlite3|sqfliteFfiInit)\b',
    );
    final offenders = <String>[];
    for (final entry in Directory('lib').listSync(recursive: true)) {
      if (entry is File &&
          entry.path.endsWith('.dart') &&
          !permitted.contains(p.normalize(entry.path)) &&
          directFactory.hasMatch(
            entry.readAsStringSync().replaceAll('super.databaseFactory', ''),
          )) {
        offenders.add(entry.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
