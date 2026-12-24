import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../support/sqlite_test_access.dart';
import 'backup_document_test.dart' as fixtures;

BackupDocument _document(Map<String, dynamic> input) =>
    const BackupValidator().validate(jsonEncode(input)).document!;

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory root;
  late Directory stagingRoot;
  late List<SqliteDatasourceBase> active;
  late List<List<Map<String, Object?>>> baseline;
  late List<List<int>> baselineBytes;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nuvora_staging_test_');
    final activeRoot = Directory(p.join(root.path, 'active'));
    await activeRoot.create();
    stagingRoot = Directory(p.join(root.path, 'staging'));
    String path(String name) => p.join(activeRoot.path, name);
    active = [
      SQLiteTaskDataSource(databasePath: path('nuvora_tasks.db')),
      SQLiteCategoryDataSource(databasePath: path('nuvora_categories.db')),
      SQLiteNoteDataSource(databasePath: path('nuvora_notes.db')),
      SQLiteReminderDataSource(databasePath: path('nuvora_reminders.db')),
      SQLiteSettingsLocalDataSource(databasePath: path('nuvora_settings.db')),
      SQLiteAnalyticsSnapshotDataSource(
        databasePath: path('nuvora_analytics.db'),
      ),
    ];
    final rows = <Map<String, Object?>>[
      {
        'id': 'live-task',
        'title': 'live',
        'created_at': 1,
        'updated_at': 1,
        'is_completed': 0,
        'priority': 'high',
        'repeat_type': 'weekly',
      },
      {'id': 'live-category', 'name': 'live category'},
      {
        'id': 'live-note',
        'title': 'live',
        'content': 'live',
        'created_at': 1,
        'updated_at': 1,
        'is_pinned': 0,
      },
      {
        'id': 'live-reminder',
        'title': 'live',
        'scheduled_at': 1,
        'reminder_type': 'task',
        'is_active': 1,
        'created_at': 1,
        'updated_at': 1,
      },
      {'id': 1, 'language': 'live', 'onboarding_stage': 'taskReview'},
      {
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
      },
    ];
    for (var i = 0; i < active.length; i++) {
      await active[i].withDatabase(
        (db) => db.insert(active[i].tableName, rows[i]),
      );
    }
    baseline = [
      for (final source in active)
        await source.withDatabase((db) => db.query(source.tableName)),
    ];
    baselineBytes = [
      for (final source in active)
        await File(source.debugInjectedDatabasePath!).readAsBytes(),
    ];
  });

  Future<void> checkActive() async {
    for (var i = 0; i < active.length; i++) {
      expect(
        await active[i].withDatabase((db) => db.query(active[i].tableName)),
        baseline[i],
      );
      expect(
        await File(active[i].debugInjectedDatabasePath!).readAsBytes(),
        baselineBytes[i],
      );
    }
  }

  String stagePath(String id, BackupDatasetName name) =>
      p.join(stagingRoot.path, id, active[name.index].databaseName);

  tearDown(() async {
    for (final source in active) {
      await (await source.db).close();
    }
    await root.delete(recursive: true);
  });

  test(
    'v2 stages six current schemas and leaves all active data unchanged',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final result = await service.prepare(_document(fixtures.fixture()));
      expect(result.isValid, isTrue);
      expect(result.backupVersion, 2);
      expect(result.recordCounts.length, 6);
      expect(result.recordCounts.values, everyElement(1));
      expect(result.integrity.values, everyElement(isTrue));
      expect(result.relationshipsValid, isTrue);
      expect(result.requiresOnboardingDecision, isFalse);
      await checkActive();
      await service.withStaging(result.id, (stage) async {
        final task = (await stage.readDataset(BackupDatasetName.tasks)).single;
        expect(task['id'], 't1');
        expect(task['category_id'], 'c1');
        expect(task['repeat_type'], 'weekly');
        expect(
          task['created_at'],
          DateTime.parse('2025-03-30T00:30:00Z').millisecondsSinceEpoch,
        );
        expect(task['archived'], 1);
        expect(task['deleted_at'], isNotNull);
        final settings = (await stage.readDataset(
          BackupDatasetName.settings,
        )).single;
        expect(settings['first_week_start_date'], '2025-03-30');
        expect(settings['onboarding_stage'], 'taskReview');
        expect(settings['onboarding_task_id'], 'reserved-not-yet-created');
        await expectLater(
          service.delete(result.id),
          throwsA(isA<BackupStagingException>()),
        );
      });
      expect((await service.inspect(result.id)).id, result.id);
      expect((await service.discover()).single.complete, isTrue);
      await service.delete(result.id);
      await checkActive();
    },
  );

  test('v1 records unknown onboarding and creates empty analytics', () async {
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    final result = await service.prepare(_document(fixtures.v1Fixture()));
    expect(result.backupVersion, 1);
    expect(result.requiresOnboardingDecision, isTrue);
    expect(result.onboardingProgressUnknown, isTrue);
    expect(result.analyticsAbsentInBackup, isTrue);
    expect(result.recordCounts[BackupDatasetName.analytics], 0);
    expect(result.warnings, hasLength(2));
    await service.withStaging(result.id, (stage) async {
      final row = (await stage.readDataset(BackupDatasetName.settings)).single;
      expect(row['onboarding_stage'], 'notStarted');
      expect(row['onboarding_welcome_page'], 0);
      expect(row['onboarding_task_id'], isNull);
      expect(row['onboarding_reminder_id'], isNull);
      expect(row['language'], 'es');
      expect(row['first_week_start_date'], '2025-03-30');
      expect(await stage.readDataset(BackupDatasetName.analytics), isEmpty);
    });
    final checked = await service.inspect(result.id);
    expect(checked.onboardingProgressUnknown, isTrue);
    await checkActive();
    await service.delete(result.id);
  });

  test('independent preparations cannot overwrite each other', () async {
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    final results = await Future.wait([
      service.prepare(_document(fixtures.fixture())),
      service.prepare(_document(fixtures.fixture())),
    ]);
    expect(results[0].id, isNot(results[1].id));
    expect(
      await Directory(p.join(stagingRoot.path, results[0].id)).exists(),
      isTrue,
    );
    expect(
      await Directory(p.join(stagingRoot.path, results[1].id)).exists(),
      isTrue,
    );
    await service.delete(results[0].id);
    expect((await service.inspect(results[1].id)).isValid, isTrue);
    await service.delete(results[1].id);
    await checkActive();
  });

  test(
    'older declared schema versions produce current staging schemas',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final input = fixtures.fixture();
      for (final key in (input['metadata']['schemaVersions'] as Map).keys) {
        input['metadata']['schemaVersions'][key] = 1;
      }
      final result = await service.prepare(_document(input));
      for (final name in BackupDatasetName.values) {
        final db = await databaseFactoryFfi.openDatabase(
          stagePath(result.id, name),
          options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
        );
        try {
          expect(await db.getVersion(), active[name.index].databaseVersion);
        } finally {
          await db.close();
        }
      }
      await service.delete(result.id);
      await checkActive();
    },
  );

  test('rejects missing reminder targets and submillisecond data', () async {
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    final badLink = fixtures.fixture();
    badLink['data']['reminders'][0]['relatedItemId'] = 'missing';
    expect(
      const BackupValidator().validate(jsonEncode(badLink)).status,
      BackupStatus.incompatible,
    );
    final fractional = fixtures.fixture();
    fractional['data']['tasks'][0]['createdAt'] = '2025-03-30T00:30:00.000001Z';
    expect(
      const BackupValidator().validate(jsonEncode(fractional)).status,
      BackupStatus.validV2,
    );
    await expectLater(
      service.prepare(_document(fractional)),
      throwsA(isA<BackupStagingException>()),
    );
    expect(await stagingRoot.exists(), isFalse);
    await checkActive();
  });

  test(
    'failed creation, insertion and validation leave active databases intact',
    () async {
      for (final failPhase in [
        'create:notes',
        'insert:reminders',
        'inserted:reminders',
        'validate:analytics',
      ]) {
        final service = BackupRestoreStagingService.forTesting(
          root: stagingRoot,
          hook: (phase, _) async {
            if (phase == failPhase) throw StateError('injected $phase');
          },
        );
        await expectLater(
          service.prepare(_document(fixtures.fixture())),
          throwsA(isA<BackupStagingException>()),
        );
        expect(await stagingRoot.list().toList(), isEmpty);
        await checkActive();
      }
    },
  );

  test(
    'schema tampering is rejected and unowned entries are never removed',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final result = await service.prepare(_document(fixtures.fixture()));
      final taskDb = await databaseFactoryFfi.openDatabase(
        stagePath(result.id, BackupDatasetName.tasks),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      try {
        await taskDb.execute('DROP INDEX idx_tasks_created_at');
      } finally {
        await taskDb.close();
      }
      await expectLater(
        service.inspect(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      final unknown = File(p.join(stagingRoot.path, result.id, 'foreign.txt'));
      await unknown.writeAsString('not owned');
      await expectLater(
        service.delete(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      expect(await unknown.readAsString(), 'not owned');
      await unknown.delete();
      await service.delete(result.id);
      await checkActive();
    },
  );

  test(
    'a colliding file is retained rather than overwritten or deleted',
    () async {
      File? foreign;
      final service = BackupRestoreStagingService.forTesting(
        root: stagingRoot,
        hook: (phase, directory) async {
          if (phase == 'create:notes') {
            expect(
              await File(
                p.join(directory.path, 'ownership-uncertain.json'),
              ).exists(),
              isTrue,
            );
            foreign = File(p.join(directory.path, 'nuvora_notes.db'));
            await foreign!.writeAsString('foreign data');
          }
        },
      );
      await expectLater(
        service.prepare(_document(fixtures.fixture())),
        throwsA(isA<BackupStagingException>()),
      );
      expect(await foreign!.readAsString(), 'foreign data');
      final entry = (await service.discover()).single;
      expect(entry.complete, isFalse);
      await expectLater(
        service.delete(entry.id),
        throwsA(isA<BackupStagingException>()),
      );
      expect(await foreign!.readAsString(), 'foreign data');
      await checkActive();
    },
  );

  test('colliding owner and ready metadata are never overwritten', () async {
    for (final name in ['owner.json', 'ready.json']) {
      final collisionRoot = Directory(p.join(root.path, 'collision-$name'));
      File? foreign;
      final service = BackupRestoreStagingService.forTesting(
        root: collisionRoot,
        hook: (phase, directory) async {
          if (phase ==
              (name == 'owner.json' ? 'directory-created' : 'publish')) {
            foreign = File(p.join(directory.path, name));
            await foreign!.writeAsString('foreign metadata');
          }
        },
      );
      await expectLater(
        service.prepare(_document(fixtures.fixture())),
        throwsA(isA<BackupStagingException>()),
      );
      expect(await foreign!.readAsString(), 'foreign metadata');
      final entry = (await service.discover()).single;
      await expectLater(
        service.delete(entry.id),
        throwsA(isA<BackupStagingException>()),
      );
      expect(await foreign!.readAsString(), 'foreign metadata');
      await checkActive();
    }
  });

  test(
    'real integrity_check failure is rejected without touching active data',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final result = await service.prepare(_document(fixtures.fixture()));
      final db = await databaseFactoryFfi.openDatabase(
        stagePath(result.id, BackupDatasetName.analytics),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      late int page;
      late int pageSize;
      try {
        page =
            (await db.rawQuery(
                  "SELECT rootpage FROM sqlite_master WHERE name = 'analytics_snapshots'",
                )).single['rootpage']!
                as int;
        pageSize =
            (await db.rawQuery('PRAGMA page_size')).single.values.single as int;
      } finally {
        await db.close();
      }
      final file = File(stagePath(result.id, BackupDatasetName.analytics));
      final bytes = await file.readAsBytes();
      bytes[(page - 1) * pageSize] = 0;
      await file.writeAsBytes(bytes, flush: true);
      await expectLater(
        service.inspect(result.id),
        throwsA(
          isA<BackupStagingException>().having(
            (e) => e.phase,
            'phase',
            'integrity',
          ),
        ),
      );
      await service.delete(result.id);
      await checkActive();
    },
  );

  test('staging does not need the active maintenance lease', () async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    await coordinator.enter();
    try {
      final result = await service.prepare(_document(fixtures.fixture()));
      expect(result.recordCounts.length, 6);
      await service.delete(result.id);
    } finally {
      coordinator.exit();
    }
    await checkActive();
  });

  test(
    'an existing filesystem lease prevents deletion by another caller',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final result = await service.prepare(_document(fixtures.fixture()));
      final lease = File(p.join(stagingRoot.path, '.${result.id}.lease'));
      await lease.create(exclusive: true);
      await expectLater(
        service.delete(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      expect(
        await File(stagePath(result.id, BackupDatasetName.tasks)).exists(),
        isTrue,
      );
      await lease.delete();
      await service.delete(result.id);
      await checkActive();
    },
  );

  test(
    'concurrent consumers and deletion cannot acquire an active lease',
    () async {
      final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final other = BackupRestoreStagingService.forTesting(root: stagingRoot);
      final result = await service.prepare(_document(fixtures.fixture()));
      final entered = Completer<void>();
      final release = Completer<void>();
      final first = service.withStaging(result.id, (_) async {
        entered.complete();
        await release.future;
      });
      await entered.future;
      await expectLater(
        other.withStaging(result.id, (_) async {}),
        throwsA(isA<BackupStagingException>()),
      );
      await expectLater(
        other.delete(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      release.complete();
      await first;
      expect((await other.inspect(result.id)).isValid, isTrue);
      await other.delete(result.id);
      await expectLater(
        other.delete(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      await checkActive();
    },
  );

  test(
    'started reads drain before release and escaped sessions expire',
    () async {
      final started = Completer<void>();
      final releaseRead = Completer<void>();
      final callbackReturned = Completer<void>();
      final service = BackupRestoreStagingService.forTesting(
        root: stagingRoot,
        hook: (phase, _) async {
          if (phase == 'read:tasks') {
            started.complete();
            await releaseRead.future;
          }
        },
      );
      final result = await service.prepare(_document(fixtures.fixture()));
      late BackupStagingSession escaped;
      var finished = false;
      final running = service
          .withStaging(result.id, (session) async {
            escaped = session;
            unawaited(session.readDataset(BackupDatasetName.tasks));
            await started.future;
            expect(
              () => session.readDataset(BackupDatasetName.notes),
              throwsStateError,
            );
            callbackReturned.complete();
          })
          .then((_) => finished = true);
      await callbackReturned.future;
      await Future<void>.delayed(Duration.zero);
      expect(finished, isFalse);
      expect(
        () => escaped.readDataset(BackupDatasetName.notes),
        throwsStateError,
      );
      await expectLater(
        service.delete(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      releaseRead.complete();
      await running;
      expect(
        () => escaped.readDataset(BackupDatasetName.tasks),
        throwsStateError,
      );
      await service.delete(result.id);
      await checkActive();
    },
  );

  test('unawaited read failures are surfaced and retain the lease', () async {
    final started = Completer<void>();
    final failRead = Completer<void>();
    final service = BackupRestoreStagingService.forTesting(
      root: stagingRoot,
      hook: (phase, _) async {
        if (phase == 'read:tasks') {
          started.complete();
          await failRead.future;
          throw StateError('injected read failure');
        }
      },
    );
    final result = await service.prepare(_document(fixtures.fixture()));
    final running = service.withStaging(result.id, (session) async {
      unawaited(session.readDataset(BackupDatasetName.tasks));
      await started.future;
    });
    final failure = expectLater(running, throwsStateError);
    await started.future;
    failRead.complete();
    await failure;
    final lease = File(p.join(stagingRoot.path, '.${result.id}.lease'));
    expect(await lease.exists(), isTrue);
    await expectLater(
      service.delete(result.id),
      throwsA(isA<BackupStagingException>()),
    );
    await checkActive();
    await lease.delete();
    await service.delete(result.id);
  });

  test(
    'close confirmation failure retains the real database and marker',
    () async {
      final service = BackupRestoreStagingService.forTesting(
        root: stagingRoot,
        afterClose: () async {
          throw StateError('injected close failure');
        },
      );
      await expectLater(
        service.prepare(_document(fixtures.fixture())),
        throwsA(isA<BackupStagingException>()),
      );
      final entry = (await service.discover()).single;
      expect(entry.complete, isFalse);
      final directory = Directory(p.join(stagingRoot.path, entry.id));
      final marker = File(p.join(directory.path, 'connection-pending.json'));
      expect(await marker.exists(), isTrue);
      final database = await databaseFactoryFfi.openDatabase(
        p.join(directory.path, 'nuvora_tasks.db'),
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      try {
        expect((await database.query('tasks')).single['id'], 't1');
      } finally {
        await database.close();
      }
      await expectLater(
        service.delete(entry.id),
        throwsA(isA<BackupStagingException>()),
      );
      await checkActive();
      await marker.delete();
      await service.delete(entry.id);
    },
  );

  test(
    'cleanup failure preserves owner and rejects incomplete staging',
    () async {
      var fail = true;
      final service = BackupRestoreStagingService.forTesting(
        root: stagingRoot,
        hook: (phase, _) async {
          if (fail && phase == 'delete:nuvora_notes.db') {
            throw StateError('injected cleanup failure');
          }
        },
      );
      final result = await service.prepare(_document(fixtures.fixture()));
      await expectLater(service.delete(result.id), throwsStateError);
      final directory = Directory(p.join(stagingRoot.path, result.id));
      expect(await File(p.join(directory.path, 'owner.json')).exists(), isTrue);
      expect(
        await File(p.join(directory.path, 'ready.json')).exists(),
        isFalse,
      );
      await expectLater(
        service.inspect(result.id),
        throwsA(isA<BackupStagingException>()),
      );
      await checkActive();
      fail = false;
      await service.delete(result.id);
    },
  );

  test('process termination preserves interrupted staging safely', () async {
    final config = Directory(p.join(root.path, 'flutter-config'));
    await config.create();
    await File(p.join(config.path, '.flutter_settings')).writeAsString(
      jsonEncode({
        'build-dir': p.relative(
          p.join(root.path, 'child-build'),
          from: Directory.current.path,
        ),
      }),
    );
    final pubCache =
        Platform.environment['PUB_CACHE'] ??
        (Platform.isWindows
            ? p.join(Platform.environment['LOCALAPPDATA']!, 'Pub', 'Cache')
            : p.join(Platform.environment['HOME']!, '.pub-cache'));
    for (final phase in [
      'directory-created',
      'owner-created',
      'owner-written',
      'created:tasks',
      'inserted:tasks',
      'validate:tasks',
      'publish',
      'published',
      'delete:nuvora_notes.db',
    ]) {
      final crashRoot = Directory(
        p.join(root.path, 'crash-${phase.replaceAll(':', '-')}'),
      );
      final child = await Process.run(
        Platform.isWindows ? 'flutter.bat' : 'flutter',
        [
          'test',
          p.join('test', 'support', 'staging_crash_worker.dart'),
          '--no-pub',
          '--no-test-assets',
          '--reporter',
          'expanded',
        ],
        runInShell: Platform.isWindows,
        environment: {
          ...Platform.environment,
          'APPDATA': config.path,
          'HOME': config.path,
          'PUB_CACHE': pubCache,
          'FLUTTER_SUPPRESS_ANALYTICS': 'true',
          'DART_SUPPRESS_ANALYTICS': 'true',
          'NUVORA_CRASH_ROOT': crashRoot.path,
          'NUVORA_CRASH_PHASE': phase,
        },
      );
      expect(
        child.exitCode,
        isNot(0),
        reason: 'Worker did not terminate: $phase',
      );
      expect(
        await File(p.join(crashRoot.path, 'crash-reached')).exists(),
        isTrue,
        reason:
            'Worker did not reach phase: $phase\n${child.stdout}\n${child.stderr}',
      );
      expect(
        await File(p.join(crashRoot.path, 'crash-reached')).readAsString(),
        phase,
        reason:
            'Worker did not reach phase: $phase\n${child.stdout}\n${child.stderr}',
      );
      final service = BackupRestoreStagingService.forTesting(root: crashRoot);
      final entry = (await service.discover()).single;
      expect(entry.complete, phase == 'published');
      await expectLater(
        service.delete(entry.id),
        throwsA(isA<BackupStagingException>()),
        reason: 'Interrupted staging was deleted at $phase',
      );
      await checkActive();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a failed consumer retains its lease and prevents deletion', () async {
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    final result = await service.prepare(_document(fixtures.fixture()));
    await expectLater(
      service.withStaging<void>(result.id, (_) async {
        throw StateError('consumer failed');
      }),
      throwsStateError,
    );
    final lease = File(p.join(stagingRoot.path, '.${result.id}.lease'));
    expect(await lease.exists(), isTrue);
    await expectLater(
      service.delete(result.id),
      throwsA(isA<BackupStagingException>()),
    );
    await lease.delete();
    await service.delete(result.id);
    await checkActive();
  });

  test('lease release failure retains the lease and blocks deletion', () async {
    var failRelease = false;
    final service = BackupRestoreStagingService.forTesting(
      root: stagingRoot,
      hook: (phase, _) async {
        if (failRelease && phase == 'release-lease') {
          throw StateError('injected lease release failure');
        }
      },
    );
    final result = await service.prepare(_document(fixtures.fixture()));
    failRelease = true;
    await expectLater(
      service.withStaging(result.id, (_) async {}),
      throwsStateError,
    );
    final lease = File(p.join(stagingRoot.path, '.${result.id}.lease'));
    expect(await lease.exists(), isTrue);
    await expectLater(
      service.delete(result.id),
      throwsA(isA<BackupStagingException>()),
    );
    await checkActive();
    failRelease = false;
    await lease.delete();
    await service.delete(result.id);
  });

  test('a retained connection marker blocks inspect and cleanup', () async {
    final service = BackupRestoreStagingService.forTesting(root: stagingRoot);
    final result = await service.prepare(_document(fixtures.fixture()));
    final directory = Directory(p.join(stagingRoot.path, result.id));
    final marker = File(p.join(directory.path, 'connection-pending.json'));
    await marker.writeAsString('unknown');
    expect((await service.discover()).single.complete, isFalse);
    await expectLater(
      service.inspect(result.id),
      throwsA(isA<BackupStagingException>()),
    );
    await expectLater(
      service.delete(result.id),
      throwsA(isA<BackupStagingException>()),
    );
    expect(
      await File(stagePath(result.id, BackupDatasetName.tasks)).exists(),
      isTrue,
    );
    await marker.delete();
    await service.delete(result.id);
    await checkActive();
  });
}
