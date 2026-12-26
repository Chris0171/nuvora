import '../../../support/sqlite_test_access.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

int _dbCounter = 0;
int _seq = 0;

SQLiteReminderDataSource _buildDS() {
  final path = 'file:reminder_test_${_dbCounter++}?mode=memory&cache=shared';
  return SQLiteReminderDataSource(databasePath: path);
}

Reminder _reminder({
  String? id,
  String title = 'Reminder',
  String? description,
  DateTime? scheduledAt,
  ReminderType type = ReminderType.task,
  bool isActive = true,
  DateTime? createdAt,
  DateTime? updatedAt,
  bool archived = false,
  String? relatedItemId,
}) {
  final now = createdAt ?? DateTime.now();
  return Reminder(
    id: id ?? 'rem-${_seq++}',
    title: title,
    description: description,
    scheduledAt: scheduledAt ?? now.add(const Duration(hours: 1)),
    type: type,
    isActive: isActive,
    createdAt: now,
    updatedAt: updatedAt,
    archived: archived,
    relatedItemId: relatedItemId,
  );
}

Future<SQLiteReminderDataSource> _buildMigratedDS() async {
  final path = 'reminder_migration_${_dbCounter++}.db';
  await databaseFactoryFfi.deleteDatabase(path);
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE reminders (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            scheduled_at INTEGER NOT NULL,
            reminder_type TEXT NOT NULL,
            is_active INTEGER NOT NULL,
            related_item_id TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    ),
  );

  final now = DateTime(2026, 8, 20, 10).millisecondsSinceEpoch;
  await db.insert('reminders', {
    'id': 'legacy-rem',
    'title': 'Legacy reminder',
    'description': 'v1 row',
    'scheduled_at': now + 3600000,
    'reminder_type': 'task',
    'is_active': 1,
    'related_item_id': 'task-1',
    'created_at': now,
    'updated_at': now,
  });
  await db.close();

  return SQLiteReminderDataSource(databasePath: path);
}

void main() {
  setUpAll(sqfliteFfiInit);

  late SQLiteReminderDataSource ds;

  setUp(() {
    _seq = 0;
    ds = _buildDS();
  });

  test('notification IDs use both tables and avoid occupied IDs', () async {
    addTearDown(() async => (await ds.db).close());
    await ds.withDatabase((database) async {
      await database.insert('reminder_notification_ids', {
        'reminder_id': 'a',
        'notification_id': 7,
      });
      await database.insert('reminder_notification_occurrences', {
        'reminder_id': 'b',
        'occurrence_at': 1,
        'notification_id': 12,
      });
    });

    expect(await ds.occurrenceNotificationIdFor('c', 2, {13}), 14);
    expect(await ds.notificationIdFor('d', {8}), 9);
    expect(await ds.occurrenceNotificationIdFor('c', 2, {}), 14);
  });

  test('invalid stored notification IDs are not silently ignored', () async {
    addTearDown(() async => (await ds.db).close());
    await ds.withDatabase(
      (database) => database.insert('reminder_notification_ids', {
        'reminder_id': 'invalid',
        'notification_id': 'not-an-integer',
      }),
    );
    await expectLater(
      ds.occurrenceNotificationIdFor('c', 2, {}),
      throwsA(isA<TypeError>()),
    );
  });

  group('createReminder + getReminders', () {
    test('round-trip persists reminder', () async {
      final reminder = _reminder(
        title: 'Dentist',
        description: 'Bring insurance',
      );
      await ds.createReminder(reminder);

      final reminders = await ds.getReminders();
      expect(reminders, hasLength(1));
      expect(reminders.first.title, 'Dentist');
      expect(reminders.first.description, 'Bring insurance');
    });

    test('returns reminders sorted by scheduled_at ASC', () async {
      final base = DateTime(2026, 8, 20, 8, 0);
      await ds.createReminder(
        _reminder(id: 'c', scheduledAt: base.add(const Duration(hours: 3))),
      );
      await ds.createReminder(
        _reminder(id: 'a', scheduledAt: base.add(const Duration(hours: 1))),
      );
      await ds.createReminder(
        _reminder(id: 'b', scheduledAt: base.add(const Duration(hours: 2))),
      );

      final reminders = await ds.getReminders();
      expect(reminders[0].id, 'a');
      expect(reminders[1].id, 'b');
      expect(reminders[2].id, 'c');
    });

    test('duplicate id throws ReminderAlreadyExistsException', () async {
      await ds.createReminder(_reminder(id: 'dup'));
      await expectLater(
        ds.createReminder(_reminder(id: 'dup')),
        throwsA(isA<ReminderAlreadyExistsException>()),
      );
    });
  });

  group('searchReminders', () {
    test('searches title and description case-insensitively', () async {
      await ds.createReminder(
        _reminder(id: 'title-match', title: 'Doctor Visit'),
      );
      await ds.createReminder(
        _reminder(
          id: 'description-match',
          title: 'Other',
          description: 'Bring the visit summary',
        ),
      );

      expect(
        (await ds.searchReminders(' doctor ')).map((reminder) => reminder.id),
        ['title-match'],
      );
      expect(
        (await ds.searchReminders('VISIT')).map((reminder) => reminder.id),
        unorderedEquals(['title-match', 'description-match']),
      );
      expect(
        (await ds.searchReminders('SUMMARY')).map((reminder) => reminder.id),
        ['description-match'],
      );
    });

    test(
      'includes archived reminders and excludes deleted reminders',
      () async {
        await ds.createReminder(
          _reminder(id: 'archived', title: 'Archived target', archived: true),
        );
        await ds.createReminder(
          _reminder(id: 'deleted', title: 'Deleted target'),
        );
        await ds.deleteReminder('deleted');

        expect(
          (await ds.searchReminders('target')).map((reminder) => reminder.id),
          ['archived'],
        );
      },
    );

    test('does not query for an empty term', () async {
      await ds.createReminder(_reminder());

      expect(await ds.searchReminders('  '), isEmpty);
    });
  });

  group('getReminderById', () {
    test('returns reminder when it exists', () async {
      await ds.createReminder(_reminder(id: 'lookup'));
      final reminder = await ds.getReminderById('lookup');
      expect(reminder?.id, 'lookup');
    });

    test('returns null for unknown id', () async {
      expect(await ds.getReminderById('missing'), isNull);
    });
  });

  group('updateReminder', () {
    test('updates title and description', () async {
      final reminder = _reminder(id: 'upd-1', title: 'Old');
      await ds.createReminder(reminder);
      await ds.updateReminder(
        reminder.copyWith(title: 'New', description: 'Updated body'),
      );

      final result = await ds.getReminderById('upd-1');
      expect(result?.title, 'New');
      expect(result?.description, 'Updated body');
    });

    test('throws ReminderNotFoundException for unknown id', () async {
      await expectLater(
        ds.updateReminder(_reminder(id: 'ghost')),
        throwsA(isA<ReminderNotFoundException>()),
      );
    });
  });

  group('soft delete', () {
    test('deleteReminder hides reminder from getReminders', () async {
      await ds.createReminder(_reminder(id: 'soft-1'));
      await ds.deleteReminder('soft-1');

      expect(await ds.getReminders(), isEmpty);
    });

    test('deleteReminder sets deleted_at and updated_at', () async {
      await ds.createReminder(_reminder(id: 'soft-2'));
      await ds.deleteReminder('soft-2');

      final database = await ds.db;
      final rows = await database.query(
        ds.tableName,
        where: 'id = ?',
        whereArgs: <Object?>['soft-2'],
      );

      expect(rows.single['deleted_at'], isNotNull);
      expect(rows.single['updated_at'], isNotNull);
    });

    test('double delete throws ReminderNotFoundException', () async {
      await ds.createReminder(_reminder(id: 'soft-3'));
      await ds.deleteReminder('soft-3');
      await expectLater(
        ds.deleteReminder('soft-3'),
        throwsA(isA<ReminderNotFoundException>()),
      );
    });
  });

  group('setReminderActive', () {
    test('deactivates existing reminder', () async {
      await ds.createReminder(_reminder(id: 'active-1', isActive: true));
      await ds.setReminderActive(reminderId: 'active-1', isActive: false);

      final reminder = await ds.getReminderById('active-1');
      expect(reminder?.isActive, isFalse);
    });

    test('reactivates existing reminder', () async {
      await ds.createReminder(_reminder(id: 'active-2', isActive: false));
      await ds.setReminderActive(reminderId: 'active-2', isActive: true);

      final reminder = await ds.getReminderById('active-2');
      expect(reminder?.isActive, isTrue);
    });

    test('throws ReminderNotFoundException for unknown id', () async {
      await expectLater(
        ds.setReminderActive(reminderId: 'ghost', isActive: true),
        throwsA(isA<ReminderNotFoundException>()),
      );
    });
  });

  group('date queries', () {
    test('filters reminders by range', () async {
      final base = DateTime(2026, 8, 20, 8, 0);
      await ds.createReminder(_reminder(id: 'r1', scheduledAt: base));
      await ds.createReminder(
        _reminder(id: 'r2', scheduledAt: base.add(const Duration(days: 1))),
      );
      await ds.createReminder(
        _reminder(id: 'r3', scheduledAt: base.add(const Duration(days: 2))),
      );

      final result = await ds.getReminders(
        from: base.add(const Duration(hours: 12)),
        to: base.add(const Duration(days: 1, hours: 12)),
      );

      expect(result, hasLength(1));
      expect(result.single.id, 'r2');
    });

    test('excludes soft-deleted reminders from ranged query', () async {
      final scheduledAt = DateTime(2026, 8, 22, 9, 0);
      await ds.createReminder(
        _reminder(id: 'range-del', scheduledAt: scheduledAt),
      );
      await ds.deleteReminder('range-del');

      final result = await ds.getReminders(
        from: scheduledAt.subtract(const Duration(hours: 1)),
        to: scheduledAt.add(const Duration(hours: 1)),
      );

      expect(result, isEmpty);
    });
  });

  group('migration', () {
    test('upgrades v1 schema and preserves rows', () async {
      final migrated = await _buildMigratedDS();
      final reminders = await migrated.getReminders();
      expect(reminders, hasLength(1));
      expect(reminders.single.title, 'Legacy reminder');
      expect(reminders.single.archived, isFalse);
      expect(reminders.single.deletedAt, isNull);

      final database = await migrated.db;
      final columns = await database.rawQuery('PRAGMA table_info(reminders)');
      final columnNames = columns.map((row) => row['name']).toSet();
      expect(columnNames, contains('archived'));
      expect(columnNames, contains('deleted_at'));
      expect(columnNames, contains('time_zone'));
      final notificationId = await migrated.notificationIdFor('legacy-rem', {});
      expect(
        (await migrated.getNotificationIds())['legacy-rem'],
        notificationId,
      );
      final occurrenceId = await migrated.occurrenceNotificationIdFor(
        'legacy-rem',
        123,
        {},
      );
      expect(occurrenceId, isNot(notificationId));
      expect(
        (await migrated.getOccurrenceNotificationIds())[('legacy-rem', 123)],
        occurrenceId,
      );
      await migrated.setTimeZoneIfMissing('legacy-rem', 'Europe/Madrid');
      await migrated.setTimeZoneIfMissing('legacy-rem', 'UTC');
      expect(
        (await migrated.getReminderById('legacy-rem'))!.timeZone,
        'Europe/Madrid',
      );
    });

    test('upgrades v3 while preserving existing notification IDs', () async {
      final path =
          'reminder_v3_migration_${DateTime.now().microsecondsSinceEpoch}_${_dbCounter++}.db';
      final oldDb = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE reminders (
                id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT,
                scheduled_at INTEGER NOT NULL, reminder_type TEXT NOT NULL,
                is_active INTEGER NOT NULL, related_item_id TEXT,
                created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
                archived INTEGER NOT NULL DEFAULT 0, deleted_at INTEGER
              )
            ''');
            await db.execute('''
              CREATE TABLE reminder_notification_ids (
                reminder_id TEXT PRIMARY KEY, notification_id INTEGER NOT NULL UNIQUE
              )
            ''');
            await db.insert('reminder_notification_ids', {
              'reminder_id': 'existing',
              'notification_id': 1000000000,
            });
          },
        ),
      );
      await oldDb.close();
      final migrated = SQLiteReminderDataSource(databasePath: path);
      addTearDown(() async {
        await (await migrated.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
      });
      expect((await migrated.getNotificationIds())['existing'], 1000000000);
      final id = await migrated.occurrenceNotificationIdFor(
        'existing',
        123,
        {},
      );
      expect(id, 1000000001);
      expect(
        await migrated.occurrenceNotificationIdFor('existing', 123, {}),
        id,
      );
    });
  });

  group('relatedItemId persistence', () {
    test('persists relatedItemId when creating reminder', () async {
      final reminder = _reminder(
        id: 'related-1',
        title: 'Task Reminder',
        relatedItemId: 'task-123',
      );
      await ds.createReminder(reminder);

      final retrieved = await ds.getReminderById('related-1');
      expect(retrieved?.relatedItemId, 'task-123');
    });

    test('preserves relatedItemId when updating reminder', () async {
      final reminder = _reminder(
        id: 'related-2',
        title: 'Original',
        relatedItemId: 'note-456',
      );
      await ds.createReminder(reminder);

      final updated = reminder.copyWith(
        title: 'Updated',
        description: 'Changed',
      );
      await ds.updateReminder(updated);

      final retrieved = await ds.getReminderById('related-2');
      expect(retrieved?.relatedItemId, 'note-456');
    });

    test('getRemindersByRelatedItemId returns matching reminders', () async {
      await ds.createReminder(_reminder(id: 'r1', relatedItemId: 'task-x'));
      await ds.createReminder(_reminder(id: 'r2', relatedItemId: 'task-x'));
      await ds.createReminder(_reminder(id: 'r3', relatedItemId: 'task-y'));
      await ds.createReminder(_reminder(id: 'r4', relatedItemId: null));

      final taskXReminders = await ds.getRemindersByRelatedItemId('task-x');
      expect(taskXReminders, hasLength(2));
      expect(taskXReminders.map((r) => r.id).toSet(), {'r1', 'r2'});
    });

    test(
      'getRemindersByRelatedItemId excludes soft-deleted reminders',
      () async {
        await ds.createReminder(_reminder(id: 'r1', relatedItemId: 'task-z'));
        await ds.createReminder(_reminder(id: 'r2', relatedItemId: 'task-z'));
        await ds.deleteReminder('r2');

        final taskZReminders = await ds.getRemindersByRelatedItemId('task-z');
        expect(taskZReminders, hasLength(1));
        expect(taskZReminders.single.id, 'r1');
      },
    );

    test(
      'getRemindersByRelatedItemId returns empty list for unknown relatedItemId',
      () async {
        await ds.createReminder(_reminder(id: 'r1', relatedItemId: 'task-1'));

        final result = await ds.getRemindersByRelatedItemId('task-999');
        expect(result, isEmpty);
      },
    );

    test(
      'relatedItemId survives full lifecycle (create, update, retrieve)',
      () async {
        final original = _reminder(
          id: 'lifecycle-1',
          title: 'Initial',
          relatedItemId: 'task-lifecycle',
        );
        await ds.createReminder(original);

        var retrieved = await ds.getReminderById('lifecycle-1');
        expect(retrieved?.relatedItemId, 'task-lifecycle');

        final updated = original.copyWith(
          title: 'Modified',
          description: 'New description',
        );
        await ds.updateReminder(updated);

        retrieved = await ds.getReminderById('lifecycle-1');
        expect(retrieved?.relatedItemId, 'task-lifecycle');
        expect(retrieved?.title, 'Modified');
        expect(retrieved?.description, 'New description');
      },
    );
  });
}
