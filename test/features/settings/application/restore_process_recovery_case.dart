import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/application/restore_notification_reconciliation.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../support/restore_recovery_worker.dart' as worker;

void registerRestoreProcessRecoveryTests() {
  setUpAll(sqfliteFfiInit);

  test('real process exits at restore and reconciliation boundaries', () async {
    final root = await Directory.systemTemp.createTemp('nuvora_recovery_');
    final pubCache =
        Platform.environment['PUB_CACHE'] ??
        (Platform.isWindows
            ? p.join(Platform.environment['LOCALAPPDATA']!, 'Pub', 'Cache')
            : p.join(Platform.environment['HOME']!, '.pub-cache'));
    for (final phase in [
      'before-commit',
      'after-commit',
      'during-cancel',
      'during-schedule',
      'after-schedule',
    ]) {
      final directory = Directory(p.join(root.path, phase));
      final config = Directory(p.join(root.path, 'config-$phase'));
      await config.create();
      await File(p.join(config.path, '.flutter_settings')).writeAsString(
        jsonEncode({
          'build-dir': p.relative(
            p.join(root.path, 'child-build-$phase'),
            from: Directory.current.path,
          ),
        }),
      );
      final result = await Process.run(
        Platform.isWindows ? 'flutter.bat' : 'flutter',
        [
          'test',
          p.join('test', 'support', 'restore_recovery_worker.dart'),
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
          'NUVORA_RECOVERY_ROOT': directory.path,
          'NUVORA_RECOVERY_PHASE': phase,
        },
      );
      expect(result.exitCode, isNot(0), reason: phase);
      final reached = File(p.join(directory.path, 'reached'));
      expect(
        await reached.exists(),
        isTrue,
        reason: '$phase\n${result.stdout}\n${result.stderr}',
      );
      expect(await reached.readAsString(), phase);
      final database = NuvoraDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(directory.path, NuvoraDatabase.filename),
      );
      final tasks = SQLiteTaskDataSource(sharedDatabase: database);
      final categories = SQLiteCategoryDataSource(sharedDatabase: database);
      final reminders = SQLiteReminderDataSource(sharedDatabase: database);
      final settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
      final analytics = SQLiteAnalyticsSnapshotDataSource(
        sharedDatabase: database,
      );
      await database.initialize();
      final marker = RestoreNotificationReconciliation(tasks);
      if (phase == 'before-commit') {
        expect((await categories.getCategories()).single.id, 'before');
        expect(await marker.pending(), isNull);
        await database.close();
        continue;
      }
      expect((await categories.getCategories()).single.id, 'c1');
      expect((await tasks.getTasksForExport()).single.categoryId, 'c1');
      expect((await settings.getSettings()).onboardingStage.name, 'taskReview');
      expect(
        (await settings.getSettings()).firstWeekStartDate,
        DateTime.utc(2025, 3, 30),
      );
      expect((await analytics.getHistory()).single.id, '2025-03-30');
      expect(await marker.pending(), isNotNull);

      final notifications = worker.DurableNotifications(
        File(p.join(directory.path, 'notifications.json')),
      );
      final before = await notifications.read();
      final scheduler = ReminderNotificationScheduler(
        repository: ReminderRepositoryImpl(dataSource: reminders),
        dataSource: reminders,
        notifications: notifications,
        permissions: worker.GrantedPermissions(),
        isNotificationsEnabled: () async =>
            (await settings.getSettings()).notificationsEnabled,
        restoreReconciliation: marker,
        platform: TargetPlatform.android,
        clock: () => DateTime.utc(2030),
      );
      await scheduler.reconcilePendingRestore();
      expect(await marker.pending(), isNull);
      final after = await notifications.read();
      expect(after[42]!.payload, 'foreign');
      expect(after.length, 3);
      expect(
        after.values
            .where((request) => request.id != 42)
            .map((request) => jsonDecode(request.payload!)['id']),
        unorderedEquals(['r1', 'r2']),
      );
      if (phase == 'during-schedule') {
        expect(notifications.scheduled, hasLength(1));
        expect(notifications.scheduled, isNot(contains(1000000000)));
      }
      if (phase == 'after-schedule') {
        expect(notifications.scheduled, isEmpty);
        expect(notifications.canceled, isEmpty);
        expect(after.keys.toSet(), before.keys.toSet());
      }
      await scheduler.reconcilePendingRestore();
      await scheduler.synchronize();
      expect((await notifications.read()).keys.toSet(), after.keys.toSet());
      expect(notifications.cancelAllCalls, 0);
      await database.close();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
