import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/application/restore_notification_reconciliation.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_transaction_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../features/settings/application/backup_document_test.dart' as fixtures;

class DurableNotifications extends Fake implements NotificationService {
  DurableNotifications(this.file, {this.phase});

  final File file;
  final String? phase;
  final scheduled = <int>[];
  final canceled = <int>[];
  int cancelAllCalls = 0;

  @override
  bool get supportsDurablePendingVerification => true;

  @override
  Future<bool> verifyDurablePendingNotifications({
    required List<PendingNotificationRequest> desired,
    required Set<int> absentIds,
  }) async {
    final actual = await read();
    return desired.every((item) {
          final value = actual[item.id];
          return value != null &&
              value.title == item.title &&
              value.body == item.body &&
              value.payload == item.payload;
        }) &&
        absentIds.every((id) => !actual.containsKey(id));
  }

  Future<Map<int, PendingNotificationRequest>> read() async {
    final rows = jsonDecode(await file.readAsString()) as List;
    return {
      for (final row in rows.cast<Map<String, dynamic>>())
        row['id'] as int: PendingNotificationRequest(
          row['id'] as int,
          row['title'] as String?,
          row['body'] as String?,
          row['payload'] as String?,
        ),
    };
  }

  Future<void> write(Map<int, PendingNotificationRequest> pending) =>
      file.writeAsString(
        jsonEncode([
          for (final item in pending.values)
            {
              'id': item.id,
              'title': item.title,
              'body': item.body,
              'payload': item.payload,
            },
        ]),
        flush: true,
      );

  void stop(String point) {
    if (phase != point) return;
    File(
      p.join(file.parent.path, 'reached'),
    ).writeAsStringSync(point, flush: true);
    if (!Process.killPid(pid, ProcessSignal.sigkill)) {
      throw StateError('Could not terminate recovery worker');
    }
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async =>
      (await read()).values.toList();

  @override
  Future<void> cancelNotification(int id) async {
    final pending = await read();
    pending.remove(id);
    await write(pending);
    canceled.add(id);
    stop('during-cancel');
  }

  @override
  Future<void> cancelAllNotifications() async {
    cancelAllCalls++;
    throw StateError('cancelAll must not be used');
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    String? payload,
  }) async {
    final pending = await read();
    pending[id] = PendingNotificationRequest(id, title, body, payload);
    await write(pending);
    scheduled.add(id);
    if (scheduled.length == 1) stop('during-schedule');
    if (scheduled.length == 2) stop('after-schedule');
  }
}

class GrantedPermissions extends Fake implements PermissionService {
  @override
  Future<NotificationPermissionStatus> status() async =>
      NotificationPermissionStatus.granted;
}

void main() {
  test('restore crash worker', () async {
    sqfliteFfiInit();
    final root = Directory(Platform.environment['NUVORA_RECOVERY_ROOT']!);
    final phase = Platform.environment['NUVORA_RECOVERY_PHASE']!;
    await root.create(recursive: true);
    final database = NuvoraDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, NuvoraDatabase.filename),
    );
    final tasks = SQLiteTaskDataSource(sharedDatabase: database);
    final reminders = SQLiteReminderDataSource(sharedDatabase: database);
    final settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
    await database.initialize();
    await tasks.withDatabase((db) async {
      await db.insert('categories', {'id': 'before', 'name': 'Before'});
      await db.insert('reminders', {
        'id': 'old',
        'title': 'Old',
        'scheduled_at': 1,
        'reminder_type': 'task',
        'is_active': 1,
        'created_at': 1,
        'updated_at': 1,
      });
      await db.insert('reminder_notification_ids', {
        'reminder_id': 'old',
        'notification_id': 1000000000,
      });
    });
    final notifications = DurableNotifications(
      File(p.join(root.path, 'notifications.json')),
      phase: phase,
    );
    await notifications.write({
      42: const PendingNotificationRequest(42, 'Foreign', '', 'foreign'),
      1000000000: PendingNotificationRequest(
        1000000000,
        'Old',
        '',
        jsonEncode({'kind': 'nuvora.reminder', 'id': 'old', 'at': 1}),
      ),
    });
    final scheduler = ReminderNotificationScheduler(
      repository: ReminderRepositoryImpl(dataSource: reminders),
      dataSource: reminders,
      notifications: notifications,
      permissions: GrantedPermissions(),
      isNotificationsEnabled: () async =>
          (await settings.getSettings()).notificationsEnabled,
      restoreReconciliation: RestoreNotificationReconciliation(tasks),
      platform: TargetPlatform.android,
      clock: () => DateTime.utc(2030),
    );
    final staging = BackupRestoreStagingService.forTesting(
      root: Directory(p.join(root.path, 'staging')),
    );
    final service = BackupRestoreOrchestrator(
      staging: staging,
      transaction: BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
        hook: (point, _) async {
          if (point == 'before-verify') notifications.stop('before-commit');
        },
      ),
      scheduler: scheduler,
      setInProgress: (_) {},
      refreshState: () async => notifications.stop('after-commit'),
    );
    final backup = fixtures.fixture();
    final data = backup['data'] as Map<String, dynamic>;
    final row = (data['reminders'] as List).single as Map<String, dynamic>;
    row
      ..['scheduledAt'] = '2035-01-01T10:00:00.000Z'
      ..['isActive'] = true
      ..['relatedItemId'] = null;
    (data['reminders'] as List).add({
      ...row,
      'id': 'r2',
      'scheduledAt': '2035-01-02T10:00:00.000Z',
    });
    ((backup['metadata'] as Map<String, dynamic>)['recordCounts']
            as Map)['reminders'] =
        2;
    await service.restore(jsonEncode(backup));
    fail('The worker did not terminate at $phase');
  });
}
