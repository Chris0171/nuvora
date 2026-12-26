import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class SQLiteAnalyticsSnapshotDataSource extends SqliteDatasourceBase
    implements AnalyticsSnapshotDataSource {
  SQLiteAnalyticsSnapshotDataSource({
    super.databaseFactory,
    super.databasePath,
    super.sharedDatabase,
  });

  @override
  String get databaseName => NuvoraDatabase.filename;

  @override
  int get databaseVersion => 1;

  @override
  String get tableName => 'analytics_snapshots';

  @override
  Future<void> onCreateSchema(SqliteSchemaExecutor db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id TEXT PRIMARY KEY NOT NULL,
        period_date TEXT NOT NULL UNIQUE,
        captured_at INTEGER NOT NULL,
        metrics_schema_version INTEGER NOT NULL CHECK (metrics_schema_version > 0),
        total_tasks INTEGER NOT NULL CHECK (total_tasks >= 0),
        completed_tasks INTEGER NOT NULL CHECK (completed_tasks >= 0),
        pending_tasks INTEGER NOT NULL CHECK (pending_tasks >= 0),
        completion_rate REAL NOT NULL CHECK (completion_rate BETWEEN 0 AND 1),
        productivity_score INTEGER NOT NULL CHECK (productivity_score BETWEEN 0 AND 100),
        completed_this_week INTEGER NOT NULL CHECK (completed_this_week >= 0),
        created_notes_this_week INTEGER NOT NULL CHECK (created_notes_this_week >= 0),
        weekly_productivity INTEGER NOT NULL CHECK (weekly_productivity BETWEEN 0 AND 100),
        total_notes INTEGER NOT NULL CHECK (total_notes >= 0),
        total_reminders INTEGER NOT NULL CHECK (total_reminders >= 0),
        active_reminders INTEGER NOT NULL CHECK (active_reminders >= 0),
        inactive_reminders INTEGER NOT NULL CHECK (inactive_reminders >= 0),
        CHECK (completed_tasks + pending_tasks = total_tasks),
        CHECK (active_reminders + inactive_reminders = total_reminders)
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(
    SqliteSchemaExecutor db,
    int oldVersion,
    int newVersion,
  ) async {}

  @override
  Future<int> getDataGeneration() =>
      withGenerationRead((database, generation) async => generation);

  @override
  Future<bool> insertIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) => withGenerationWrite(dataGeneration, (database) async {
    final insertedRowId = await database.insert(
      tableName,
      _toMap(snapshot),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return insertedRowId != 0;
  });

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) =>
      withDatabase((database) async {
        final rows = await database.query(
          tableName,
          where: 'period_date = ?',
          whereArgs: [periodDate],
          limit: 1,
        );
        return rows.isEmpty ? null : _fromMap(rows.first);
      });

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) => withDatabase((database) async {
    final clauses = <String>[];
    final arguments = <Object?>[];
    if (fromPeriodDate != null) {
      clauses.add('period_date >= ?');
      arguments.add(fromPeriodDate);
    }
    if (toPeriodDate != null) {
      clauses.add('period_date <= ?');
      arguments.add(toPeriodDate);
    }
    final rows = await database.query(
      tableName,
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: clauses.isEmpty ? null : arguments,
      orderBy: 'period_date ASC',
    );
    return rows.map(_fromMap).toList(growable: false);
  });

  Map<String, Object?> _toMap(InsightsSnapshot snapshot) {
    return {
      'id': snapshot.id,
      'period_date': snapshot.periodDate,
      'captured_at': snapshot.capturedAt.millisecondsSinceEpoch,
      'metrics_schema_version': snapshot.metricsSchemaVersion,
      'total_tasks': snapshot.totalTasks,
      'completed_tasks': snapshot.completedTasks,
      'pending_tasks': snapshot.pendingTasks,
      'completion_rate': snapshot.completionRate,
      'productivity_score': snapshot.productivityScore,
      'completed_this_week': snapshot.completedThisWeek,
      'created_notes_this_week': snapshot.createdNotesThisWeek,
      'weekly_productivity': snapshot.weeklyProductivity,
      'total_notes': snapshot.totalNotes,
      'total_reminders': snapshot.totalReminders,
      'active_reminders': snapshot.activeReminders,
      'inactive_reminders': snapshot.inactiveReminders,
    };
  }

  InsightsSnapshot _fromMap(Map<String, Object?> map) {
    final completionRate = map['completion_rate'];
    if (completionRate is! num) {
      throw FormatException('Stored snapshot completion rate is invalid');
    }

    return InsightsSnapshot(
      id: _requiredString(map, 'id'),
      periodDate: _requiredString(map, 'period_date'),
      capturedAt: DateTime.fromMillisecondsSinceEpoch(
        _requiredInt(map, 'captured_at'),
        isUtc: true,
      ),
      metricsSchemaVersion: _requiredInt(map, 'metrics_schema_version'),
      totalTasks: _requiredInt(map, 'total_tasks'),
      completedTasks: _requiredInt(map, 'completed_tasks'),
      pendingTasks: _requiredInt(map, 'pending_tasks'),
      completionRate: completionRate.toDouble(),
      productivityScore: _requiredInt(map, 'productivity_score'),
      completedThisWeek: _requiredInt(map, 'completed_this_week'),
      createdNotesThisWeek: _requiredInt(map, 'created_notes_this_week'),
      weeklyProductivity: _requiredInt(map, 'weekly_productivity'),
      totalNotes: _requiredInt(map, 'total_notes'),
      totalReminders: _requiredInt(map, 'total_reminders'),
      activeReminders: _requiredInt(map, 'active_reminders'),
      inactiveReminders: _requiredInt(map, 'inactive_reminders'),
    );
  }

  String _requiredString(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! String) {
      throw FormatException('Stored snapshot field "$key" is invalid');
    }
    return value;
  }

  int _requiredInt(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! int) {
      throw FormatException('Stored snapshot field "$key" is invalid');
    }
    return value;
  }
}
