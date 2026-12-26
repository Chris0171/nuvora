import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory directory;
  late Database database;
  late List<SqliteDatasourceBase> sources;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('nuvora_schema_probe_');
    sources = <SqliteDatasourceBase>[
      SQLiteTaskDataSource(),
      SQLiteCategoryDataSource(),
      SQLiteNoteDataSource(),
      SQLiteReminderDataSource(),
      SQLiteSettingsLocalDataSource(),
      SQLiteAnalyticsSnapshotDataSource(),
    ];
    database = await databaseFactoryFfi.openDatabase(
      p.join(directory.path, 'probe.db'),
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          for (final source in sources) {
            await source.databaseOpenOptions().onCreate!(
              db,
              source.databaseVersion,
            );
          }
        },
      ),
    );
  });

  test(
    'combined schema matches every current standalone module schema',
    () async {
      final versions = {
        'tasks': 3,
        'categories': 1,
        'notes': 2,
        'reminders': 4,
        'user_settings': 8,
        'analytics_snapshots': 1,
      };
      final standaloneObjects = <Map<String, Object?>>[];
      for (final source in sources) {
        expect(source.databaseVersion, versions[source.tableName]);
        final standalone = await databaseFactoryFfi.openDatabase(
          p.join(directory.path, '${source.tableName}.db'),
          options: source.databaseOpenOptions(singleInstance: false),
        );
        try {
          expect(await standalone.getVersion(), versions[source.tableName]);
          final objects = await standalone.rawQuery(
            "SELECT type, name, tbl_name, sql FROM sqlite_master "
            "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
          );
          standaloneObjects.addAll(objects);
          for (final table in objects.where((row) => row['type'] == 'table')) {
            final name = table['name']! as String;
            for (final pragma in [
              'table_xinfo',
              'foreign_key_list',
              'index_list',
            ]) {
              expect(
                await database.rawQuery('PRAGMA $pragma("$name")'),
                await standalone.rawQuery('PRAGMA $pragma("$name")'),
                reason: '$pragma differs for $name',
              );
            }
            final indexes = await standalone.rawQuery(
              'PRAGMA index_list("$name")',
            );
            for (final index in indexes) {
              final indexName = index['name']! as String;
              expect(
                await database.rawQuery('PRAGMA index_xinfo("$indexName")'),
                await standalone.rawQuery('PRAGMA index_xinfo("$indexName")'),
                reason: 'Index definition differs for $indexName',
              );
            }
          }
        } finally {
          await standalone.close();
        }
      }
      final combinedObjects = await database.rawQuery(
        "SELECT type, name, tbl_name, sql FROM sqlite_master "
        "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
      );
      expect(combinedObjects, unorderedEquals(standaloneObjects));
    },
  );

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  test(
    'current module schemas can be created together without collisions',
    () async {
      final tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%'",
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
        ]),
      );
      final indexes = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND name NOT LIKE 'sqlite_%'",
      );
      expect(
        indexes.map((row) => row['name']),
        unorderedEquals([
          'idx_tasks_created_at',
          'idx_tasks_deleted_created',
          'idx_tasks_active_created',
          'idx_categories_name_nocase',
          'idx_notes_active_updated',
          'idx_reminders_active_scheduled',
          'idx_reminders_deleted_scheduled',
          'idx_reminders_related_item',
        ]),
      );
      expect(
        (await database.rawQuery('PRAGMA foreign_keys')).single.values.single,
        1,
      );
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      for (final table in [
        'tasks',
        'categories',
        'notes',
        'reminders',
        'reminder_notification_ids',
        'reminder_notification_occurrences',
        'user_settings',
        'analytics_snapshots',
      ]) {
        expect(
          await database.rawQuery('PRAGMA foreign_key_list($table)'),
          isEmpty,
        );
      }
      expect(
        await database.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'trigger'",
        ),
        isEmpty,
      );
    },
  );

  test('a transaction can roll back writes across module tables', () async {
    await expectLater(
      database.transaction((txn) async {
        await txn.insert('categories', {'id': 'c1', 'name': 'Category'});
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
        throw StateError('abort');
      }),
      throwsStateError,
    );
    expect(await database.query('categories'), isEmpty);
    expect(await database.query('tasks'), isEmpty);
  });
}
