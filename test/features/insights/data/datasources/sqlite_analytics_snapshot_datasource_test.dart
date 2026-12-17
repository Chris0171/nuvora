import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _databaseSequence = 0;

SQLiteAnalyticsSnapshotDataSource _inMemoryDataSource() {
  return SQLiteAnalyticsSnapshotDataSource(
    databaseFactory: databaseFactoryFfi,
    databasePath:
        'file:analytics_snapshot_test_${_databaseSequence++}?mode=memory&cache=shared',
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'stores one immutable snapshot per day and creates schema version 1',
    () async {
      final dataSource = _inMemoryDataSource();
      addTearDown(() async => (await dataSource.db).close());
      final first = _snapshot(DateTime(2026, 6, 16, 9));
      final laterSameDay = _snapshot(DateTime(2026, 6, 16, 18));

      expect(await dataSource.insertIfAbsent(first), isTrue);
      expect(await dataSource.insertIfAbsent(laterSameDay), isFalse);
      final stored = await dataSource.getForPeriodDate('2026-06-16');
      expect(stored?.capturedAt, first.capturedAt);
      expect(stored?.totalTasks, first.totalTasks);
      final versionRows = await (await dataSource.db).rawQuery(
        'PRAGMA user_version',
      );
      expect(versionRows.single['user_version'], 1);
    },
  );

  test('returns a date-bounded history in ascending order', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());
    for (final date in [
      DateTime(2026, 6, 4),
      DateTime(2026, 6, 2),
      DateTime(2026, 6, 3),
    ]) {
      await dataSource.insertIfAbsent(_snapshot(date));
    }

    final history = await dataSource.getHistory(
      fromPeriodDate: '2026-06-03',
      toPeriodDate: '2026-06-04',
    );

    expect(history.map((snapshot) => snapshot.periodDate), [
      '2026-06-03',
      '2026-06-04',
    ]);
  });

  test('snapshots survive closing and reopening the SQLite database', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_analytics_snapshot_test_',
    );
    final databasePath = p.join(directory.path, 'analytics.db');
    final first = SQLiteAnalyticsSnapshotDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );

    try {
      final snapshot = _snapshot(DateTime(2026, 1, 1, 23, 59));
      await first.insertIfAbsent(snapshot);
      await (await first.db).close();

      final reopened = SQLiteAnalyticsSnapshotDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final restored = await reopened.getForPeriodDate('2026-01-01');
      expect(restored?.periodDate, snapshot.periodDate);
      expect(restored?.capturedAt, snapshot.capturedAt);
      expect(restored?.completionRate, snapshot.completionRate);
      await (await reopened.db).close();
    } finally {
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });

  test('rejects invalid stored metrics rather than returning them', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());
    await dataSource.insertIfAbsent(_snapshot(DateTime(2026, 6, 16)));
    final database = await dataSource.db;
    await database.execute('PRAGMA ignore_check_constraints = ON');
    await database.update(
      dataSource.tableName,
      {'completion_rate': 2},
      where: 'period_date = ?',
      whereArgs: ['2026-06-16'],
    );

    expect(
      () => dataSource.getForPeriodDate('2026-06-16'),
      throwsA(isA<FormatException>()),
    );
  });
}

InsightsSnapshot _snapshot(DateTime capturedAt) {
  return InsightsSnapshot(
    id: InsightsSnapshot.periodDateFor(capturedAt),
    periodDate: InsightsSnapshot.periodDateFor(capturedAt),
    capturedAt: capturedAt,
    metricsSchemaVersion: 1,
    totalTasks: 1,
    completedTasks: 1,
    pendingTasks: 0,
    completionRate: 1,
    productivityScore: 10,
    completedThisWeek: 1,
    createdNotesThisWeek: 0,
    weeklyProductivity: 50,
    totalNotes: 0,
    totalReminders: 0,
    activeReminders: 0,
    inactiveReminders: 0,
  );
}
