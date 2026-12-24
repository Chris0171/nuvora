import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/reminders/data/datasources/reminder_local_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class SQLiteReminderDataSource extends SqliteDatasourceBase
    implements ReminderDataSource {
  SQLiteReminderDataSource({super.databaseFactory, super.databasePath});

  @override
  String get databaseName => 'nuvora_reminders.db';

  @override
  int get databaseVersion => 4;

  @override
  String get tableName => 'reminders';

  @override
  Future<void> onCreateSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        scheduled_at INTEGER NOT NULL,
        time_zone TEXT,
        reminder_type TEXT NOT NULL,
        is_active INTEGER NOT NULL,
        related_item_id TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        deleted_at INTEGER
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_reminders_active_scheduled '
      'ON $tableName(scheduled_at ASC) WHERE deleted_at IS NULL AND is_active = 1',
    );
    await db.execute(
      'CREATE INDEX idx_reminders_deleted_scheduled '
      'ON $tableName(deleted_at, scheduled_at ASC)',
    );
    await db.execute(
      'CREATE INDEX idx_reminders_related_item '
      'ON $tableName(related_item_id, scheduled_at ASC)',
    );
    await _createNotificationIdsTable(db);
    await _createOccurrenceIdsTable(db);
  }

  @override
  Future<void> onUpgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('ALTER TABLE $tableName ADD COLUMN deleted_at INTEGER');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_reminders_active_scheduled '
        'ON $tableName(scheduled_at ASC) WHERE deleted_at IS NULL AND is_active = 1',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_reminders_deleted_scheduled '
        'ON $tableName(deleted_at, scheduled_at ASC)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_reminders_related_item '
        'ON $tableName(related_item_id, scheduled_at ASC)',
      );
    }
    if (oldVersion < 3) {
      await _createNotificationIdsTable(db);
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN time_zone TEXT');
      await _createOccurrenceIdsTable(db);
    }
  }

  Future<void> _createNotificationIdsTable(Database db) => db.execute('''
    CREATE TABLE reminder_notification_ids (
      reminder_id TEXT PRIMARY KEY,
      notification_id INTEGER NOT NULL UNIQUE
    )
  ''');

  Future<void> _createOccurrenceIdsTable(Database db) => db.execute('''
    CREATE TABLE reminder_notification_occurrences (
      reminder_id TEXT NOT NULL,
      occurrence_at INTEGER NOT NULL,
      notification_id INTEGER NOT NULL UNIQUE,
      PRIMARY KEY (reminder_id, occurrence_at)
    )
  ''');

  Future<Map<String, int>> getNotificationIds() =>
      withDatabase((database) async {
        final rows = await database.query('reminder_notification_ids');
        return {
          for (final row in rows)
            row['reminder_id']! as String: row['notification_id']! as int,
        };
      });

  Future<int> notificationIdFor(
    String reminderId,
    Set<int> occupiedIds,
  ) => withDatabase((database) async {
    return database.transaction((txn) async {
      final existing = await txn.query(
        'reminder_notification_ids',
        columns: ['notification_id'],
        where: 'reminder_id = ?',
        whereArgs: [reminderId],
      );
      if (existing.isNotEmpty) {
        final id = existing.single['notification_id']! as int;
        if (!occupiedIds.contains(id)) return id;
        await txn.delete(
          'reminder_notification_ids',
          where: 'reminder_id = ?',
          whereArgs: [reminderId],
        );
      }
      final maximum = await txn.rawQuery(
        'SELECT MAX(notification_id) AS maximum FROM reminder_notification_ids',
      );
      var id = ((maximum.single['maximum'] as int?) ?? 999999999) + 1;
      final occurrenceIds = await txn.query(
        'reminder_notification_occurrences',
        columns: ['notification_id'],
      );
      final reserved = occurrenceIds
          .map((row) => row['notification_id']! as int)
          .toSet();
      while (occupiedIds.contains(id) || reserved.contains(id)) {
        id++;
      }

      if (id > 2147483647) {
        throw StateError('No reminder notification IDs are available');
      }
      await txn.insert('reminder_notification_ids', {
        'reminder_id': reminderId,
        'notification_id': id,
      });
      return id;
    });
  });

  Future<Map<(String, int), int>> getOccurrenceNotificationIds() =>
      withDatabase((database) async {
        final rows = await database.query('reminder_notification_occurrences');
        return {
          for (final row in rows)
            (row['reminder_id']! as String, row['occurrence_at']! as int):
                row['notification_id']! as int,
        };
      });

  Future<int> occurrenceNotificationIdFor(
    String reminderId,
    int occurrenceAt,
    Set<int> occupiedIds,
  ) => withDatabase((database) async {
    return database.transaction((txn) async {
      final existing = await txn.query(
        'reminder_notification_occurrences',
        columns: ['notification_id'],
        where: 'reminder_id = ? AND occurrence_at = ?',
        whereArgs: [reminderId, occurrenceAt],
      );
      if (existing.isNotEmpty) {
        final id = existing.single['notification_id']! as int;
        if (!occupiedIds.contains(id)) return id;
        await txn.delete(
          'reminder_notification_occurrences',
          where: 'reminder_id = ? AND occurrence_at = ?',
          whereArgs: [reminderId, occurrenceAt],
        );
      }
      final rows = await txn.rawQuery('''
            SELECT MAX(notification_id) AS maximum FROM (
              SELECT notification_id FROM reminder_notification_ids
              UNION ALL
              SELECT notification_id FROM reminder_notification_occurrences
            )
          ''');
      var id = ((rows.single['maximum'] as int?) ?? 999999999) + 1;
      while (occupiedIds.contains(id)) {
        id++;
      }
      if (id > 2147483647) {
        throw StateError('No reminder notification IDs are available');
      }
      await txn.insert('reminder_notification_occurrences', {
        'reminder_id': reminderId,
        'occurrence_at': occurrenceAt,
        'notification_id': id,
      });
      return id;
    });
  });

  Future<void> setTimeZoneIfMissing(String reminderId, String timeZone) =>
      withDatabase((database) async {
        await database.update(
          tableName,
          {'time_zone': timeZone},
          where: 'id = ? AND time_zone IS NULL',
          whereArgs: [reminderId],
        );
      });

  Map<String, Object?> _reminderToMap(Reminder reminder) {
    return <String, Object?>{
      'id': reminder.id,
      'title': reminder.title,
      'description': reminder.description,
      'scheduled_at': reminder.scheduledAt.millisecondsSinceEpoch,
      'time_zone': reminder.timeZone,
      'reminder_type': reminder.type.name,
      'is_active': reminder.isActive ? 1 : 0,
      'related_item_id': reminder.relatedItemId,
      'created_at': reminder.createdAt.millisecondsSinceEpoch,
      'updated_at': reminder.updatedAt.millisecondsSinceEpoch,
      'archived': reminder.archived ? 1 : 0,
      'deleted_at': reminder.deletedAt?.millisecondsSinceEpoch,
    };
  }

  Reminder _reminderFromMap(Map<String, Object?> map) {
    return Reminder(
      id: map['id']! as String,
      title: map['title']! as String,
      description: map['description'] as String?,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(
        map['scheduled_at']! as int,
      ),
      timeZone: map['time_zone'] as String?,
      type: ReminderType.values.byName(map['reminder_type']! as String),
      isActive: (map['is_active']! as int) == 1,
      relatedItemId: map['related_item_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']! as int),
      archived: (map['archived'] as int? ?? 0) == 1,
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(map['deleted_at']! as int),
    );
  }

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) =>
      withDatabase((database) async {
        final clauses = <String>['deleted_at IS NULL'];
        final args = <Object?>[];

        if (from != null) {
          clauses.add('scheduled_at >= ?');
          args.add(from.millisecondsSinceEpoch);
        }
        if (to != null) {
          clauses.add('scheduled_at <= ?');
          args.add(to.millisecondsSinceEpoch);
        }

        final rows = await database.query(
          tableName,
          where: clauses.join(' AND '),
          whereArgs: args,
          orderBy: 'scheduled_at ASC',
        );
        return rows.map(_reminderFromMap).toList(growable: false);
      });

  @override
  Future<List<Reminder>> searchReminders(String query) {
    final cleanedQuery = query.trim();
    if (cleanedQuery.isEmpty) return Future.value(const <Reminder>[]);

    return withDatabase((database) async {
      final pattern = '%$cleanedQuery%';
      final rows = await database.query(
        tableName,
        where:
            'deleted_at IS NULL AND (title LIKE ? COLLATE NOCASE OR description LIKE ? COLLATE NOCASE)',
        whereArgs: <Object?>[pattern, pattern],
        orderBy: 'scheduled_at ASC',
      );
      return rows.map(_reminderFromMap).toList(growable: false);
    });
  }

  @override
  Future<List<Reminder>> getRemindersForExport() => withDatabase((
    database,
  ) async {
    final rows = await database.query(tableName, orderBy: 'scheduled_at ASC');
    return rows.map(_reminderFromMap).toList(growable: false);
  });

  @override
  Future<Reminder?> getReminderById(String reminderId) =>
      withDatabase((database) async {
        final rows = await database.query(
          tableName,
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: <Object?>[reminderId],
          limit: 1,
        );
        if (rows.isEmpty) return null;
        return _reminderFromMap(rows.first);
      });

  @override
  Future<List<Reminder>> getRemindersByRelatedItemId(String relatedItemId) =>
      withDatabase((database) async {
        final rows = await database.query(
          tableName,
          where: 'related_item_id = ? AND deleted_at IS NULL',
          whereArgs: <Object?>[relatedItemId],
          orderBy: 'scheduled_at ASC',
        );
        return rows.map(_reminderFromMap).toList(growable: false);
      });

  @override
  Future<void> createReminder(Reminder reminder) =>
      withDatabase((database) async {
        logger.debug('createReminder', reminder.id);
        try {
          await database.insert(
            tableName,
            _reminderToMap(reminder),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        } on DatabaseException catch (e) {
          if (e.isUniqueConstraintError()) {
            throw ReminderAlreadyExistsException(reminder.id);
          }
          rethrow;
        }
      });

  @override
  Future<void> updateReminder(Reminder reminder) =>
      withDatabase((database) async {
        logger.debug('updateReminder', reminder.id);
        final normalized = reminder.copyWith(updatedAt: DateTime.now());
        final updated = await database.update(
          tableName,
          _reminderToMap(normalized),
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: <Object?>[reminder.id],
        );

        if (updated == 0) {
          throw ReminderNotFoundException(reminder.id);
        }
      });

  @override
  Future<void> deleteReminder(String reminderId) =>
      withDatabase((database) async {
        logger.debug('deleteReminder (soft)', reminderId);
        final now = DateTime.now().millisecondsSinceEpoch;
        final deleted = await database.update(
          tableName,
          <String, Object?>{'deleted_at': now, 'updated_at': now},
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: <Object?>[reminderId],
        );

        if (deleted == 0) {
          throw ReminderNotFoundException(reminderId);
        }
      });

  @override
  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
  }) => withDatabase((database) async {
    final updated = await database.update(
      tableName,
      <String, Object?>{
        'is_active': isActive ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[reminderId],
    );

    if (updated == 0) {
      throw ReminderNotFoundException(reminderId);
    }
  });
}
