import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/data/repositories/note_repository_impl.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/application/restore_notification_reconciliation.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_file_picker.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_transaction_service.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'backup_document_test.dart' as fixtures;

class _PausedReminderRepository extends ReminderRepositoryImpl {
  _PausedReminderRepository({required super.dataSource});

  final started = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) async {
    final oldReminders = await super.getReminders(from: from, to: to);
    started.complete();
    await resume.future;
    return oldReminders;
  }
}

class _Notifications extends Fake implements NotificationService {
  final pending = <int, PendingNotificationRequest>{};
  final canceled = <int>[];
  final scheduled = <int>[];
  bool failSchedule = false;
  bool failCancel = false;
  bool durableVerified = true;
  Map<int, PendingNotificationRequest>? durablePending;
  int? failPendingAt;
  int? omitPendingAt;
  int pendingReads = 0;
  int cancelCalls = 0;
  int? failAfter;
  int cancelAllCalls = 0;
  Completer<void>? cancelStarted;
  Completer<void>? allowCancel;
  Completer<void>? allowInitialize;
  Completer<void>? scheduleStarted;
  Completer<void>? allowSchedule;

  @override
  bool get supportsDurablePendingVerification => durableVerified;

  @override
  Future<bool> verifyDurablePendingNotifications({
    required List<PendingNotificationRequest> desired,
    required Set<int> absentIds,
  }) async {
    final actual = durablePending ?? pending;
    return desired.every((item) {
          final value = actual[item.id];
          return value != null &&
              value.title == item.title &&
              value.body == item.body &&
              value.payload == item.payload;
        }) &&
        absentIds.every((id) => !actual.containsKey(id));
  }

  @override
  Future<void> initialize() async {
    await allowInitialize?.future;
  }

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    pendingReads++;
    if (pendingReads == failPendingAt) {
      throw StateError('pending query failed');
    }
    if (pendingReads == omitPendingAt) return [];
    return pending.values.toList();
  }

  @override
  Future<void> cancelNotification(int id) async {
    cancelCalls++;
    if (failCancel) throw StateError('cancel failed');
    final started = cancelStarted;
    if (started != null && !started.isCompleted) {
      started.complete();
      await allowCancel!.future;
    }
    canceled.add(id);
    pending.remove(id);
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
    final started = scheduleStarted;
    if (started != null && !started.isCompleted) {
      started.complete();
      await allowSchedule!.future;
    }
    if (failSchedule || (failAfter != null && scheduled.length >= failAfter!)) {
      throw StateError('schedule failed');
    }
    scheduled.add(id);
    pending[id] = PendingNotificationRequest(id, title, body, payload);
  }
}

class _Permissions extends Fake implements PermissionService {
  @override
  Future<NotificationPermissionStatus> status() async =>
      NotificationPermissionStatus.granted;
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  late Directory root;
  late NuvoraDatabase database;
  late SQLiteTaskDataSource tasks;
  late SQLiteCategoryDataSource categories;
  late SQLiteNoteDataSource notes;
  late SQLiteReminderDataSource reminders;
  late SQLiteSettingsLocalDataSource settings;
  late SQLiteAnalyticsSnapshotDataSource analytics;
  late BackupRestoreStagingService staging;
  late _Notifications notifications;
  late ReminderNotificationScheduler scheduler;
  late ProviderContainer container;
  String? selectedBackup;
  var failDuringRestore = false;

  ReminderNotificationScheduler makeScheduler({
    TargetPlatform platform = TargetPlatform.android,
  }) => ReminderNotificationScheduler(
    repository: ReminderRepositoryImpl(dataSource: reminders),
    dataSource: reminders,
    notifications: notifications,
    permissions: _Permissions(),
    tasks: TaskRepositoryImpl(dataSource: tasks),
    notes: NoteRepositoryImpl(dataSource: notes),
    isNotificationsEnabled: () async =>
        (await settings.getSettings()).notificationsEnabled,
    restoreReconciliation: RestoreNotificationReconciliation(tasks),
    platform: platform,
    clock: () => DateTime.utc(2030),
  );

  Map<String, dynamic> backup({bool mappings = false}) {
    final result = fixtures.fixture();
    final data = result['data'] as Map<String, dynamic>;
    final task = (data['tasks'] as List).single as Map<String, dynamic>;
    task['archived'] = false;
    task['deletedAt'] = null;
    final reminder = (data['reminders'] as List).single as Map<String, dynamic>;
    reminder['scheduledAt'] = '2035-01-01T10:00:00.000Z';
    reminder['isActive'] = true;
    reminder['relatedItemId'] = null;
    (data['reminders'] as List).add({
      ...reminder,
      'id': 'r2',
      'type': 'note',
      'relatedItemId': 'n1',
      'isActive': false,
    });
    ((result['metadata'] as Map<String, dynamic>)['recordCounts']
            as Map)['reminders'] =
        2;
    if (mappings) {
      data['notificationMappings'] = {
        'reminders': [
          {'reminderId': 'r1', 'notificationId': 1000000100},
        ],
        'occurrences': <Object>[],
      };
    }
    return result;
  }

  setUp(() async {
    selectedBackup = null;
    failDuringRestore = false;
    root = await Directory.systemTemp.createTemp(
      'nuvora_restore_orchestrator_',
    );
    database = NuvoraDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, NuvoraDatabase.filename),
    );
    tasks = SQLiteTaskDataSource(sharedDatabase: database);
    categories = SQLiteCategoryDataSource(sharedDatabase: database);
    notes = SQLiteNoteDataSource(sharedDatabase: database);
    reminders = SQLiteReminderDataSource(sharedDatabase: database);
    settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
    analytics = SQLiteAnalyticsSnapshotDataSource(sharedDatabase: database);
    staging = BackupRestoreStagingService.forTesting(
      root: Directory(p.join(root.path, 'staging')),
    );
    await database.initialize();
    await tasks.withDatabase((db) async {
      await db.insert('tasks', {
        'id': 'old-task',
        'title': 'Old Task',
        'created_at': 1,
        'updated_at': 1,
        'is_completed': 0,
        'priority': 'high',
        'repeat_type': 'none',
      });
      await db.insert('reminders', {
        'id': 'old-reminder',
        'title': 'Old reminder',
        'scheduled_at': 1,
        'reminder_type': 'task',
        'is_active': 1,
        'created_at': 1,
        'updated_at': 1,
      });
      await db.insert('notes', {
        'id': 'old-note',
        'title': 'Old Note',
        'content': 'Old',
        'created_at': 1,
        'updated_at': 1,
        'is_pinned': 0,
      });
      await db.insert('reminder_notification_ids', {
        'reminder_id': 'old-reminder',
        'notification_id': 1000000000,
      });
      await db.insert('reminder_notification_occurrences', {
        'reminder_id': 'old-reminder',
        'occurrence_at': 123,
        'notification_id': 1000000001,
      });
    });
    notifications = _Notifications();
    notifications.pending[1000000000] = PendingNotificationRequest(
      1000000000,
      'Old reminder',
      '',
      jsonEncode({'kind': 'nuvora.reminder', 'id': 'old-reminder', 'at': 1}),
    );
    notifications.pending[42] = const PendingNotificationRequest(
      42,
      'Foreign',
      '',
      'foreign-payload',
    );
    notifications.pending[1000000001] = PendingNotificationRequest(
      1000000001,
      'Old occurrence',
      '',
      jsonEncode({'kind': 'nuvora.reminder', 'id': 'old-reminder', 'at': 123}),
    );
    scheduler = makeScheduler();
    container = ProviderContainer(
      overrides: [
        taskDataSourceProvider.overrideWithValue(tasks),
        categoryDataSourceProvider.overrideWithValue(categories),
        noteDataSourceProvider.overrideWithValue(notes),
        reminderDataSourceProvider.overrideWithValue(reminders),
        settingsLocalDataSourceProvider.overrideWithValue(settings),
        analyticsSnapshotDataSourceProvider.overrideWithValue(analytics),
        reminderNotificationSchedulerProvider.overrideWithValue(scheduler),
        notificationPermissionProvider.overrideWith(
          (ref) async => NotificationPermissionStatus.granted,
        ),
        backupRestoreStagingServiceProvider.overrideWithValue(staging),
        backupFilePickerProvider.overrideWithValue(() async => selectedBackup),
        backupRestoreTransactionServiceProvider.overrideWithValue(
          BackupRestoreTransactionService.forTesting(
            staging: staging,
            database: database,
            hook: (phase, transaction) async {
              if (failDuringRestore && phase == 'after-delete:tasks') {
                throw StateError('Injected restore failure');
              }
            },
          ),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
    await root.delete(recursive: true);
  });

  testWidgets(
    'Settings restores all datasets to SQLite and reports pending notifications',
    (tester) async {
      await tester.runAsync(() async {
        selectedBackup = jsonEncode(backup(mappings: true));
        notifications.durableVerified = false;
        await Future.wait([
          container.read(tasksProvider.future),
          container.read(notesProvider.future),
          container.read(userSettingsProvider.future),
          container.read(notificationPermissionProvider.future),
        ]);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SettingsScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final button = find.byKey(const ValueKey('settings-restore-data'));
        for (var i = 0; i < 12 && button.evaluate().isEmpty; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -450),
          );
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.ensureVisible(button);
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Tasks: 1'), findsOneWidget);
        expect(find.text('Reminders: 2'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('settings-confirm-restore')),
        );
        await tester.pump();
        for (
          var i = 0;
          i < 400 && container.read(restoreResultProvider) == null;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 50));
        }
        final result = container.read(restoreResultProvider);
        expect(result?.status, BackupRestoreStatus.pending);
        expect((await tasks.getTasksForExport()).single.id, 't1');
        expect((await categories.getCategories()).single.id, 'c1');
        expect((await notes.getNotesForExport()).single.id, 'n1');
        expect((await reminders.getRemindersForExport()).length, 2);
        expect((await settings.getSettings()).language, 'es');
        expect((await analytics.getHistory()).single.id, '2025-03-30');
        expect(
          (await reminders.getNotificationMappings()).reminders['r1'],
          1000000100,
        );
        expect(
          await RestoreNotificationReconciliation(tasks).pending(),
          isNotNull,
        );
        expect((await container.read(tasksProvider.future)).single.id, 't1');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    },
  );

  testWidgets('Settings reports a rollback without replacing existing data', (
    tester,
  ) async {
    await tester.runAsync(() async {
      selectedBackup = jsonEncode(backup());
      failDuringRestore = true;
      await Future.wait([
        container.read(tasksProvider.future),
        container.read(notesProvider.future),
        container.read(userSettingsProvider.future),
        container.read(notificationPermissionProvider.future),
      ]);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final button = find.byKey(const ValueKey('settings-restore-data'));
      await tester.ensureVisible(button);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('settings-confirm-restore')));
      await tester.pump();
      for (
        var i = 0;
        i < 400 && container.read(restoreResultProvider) == null;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        container.read(restoreResultProvider)?.status,
        BackupRestoreStatus.notCommitted,
      );
      expect((await tasks.getTasksForExport()).single.id, 'old-task');
      expect((await notes.getNotesForExport()).single.id, 'old-note');
      expect(
        (await reminders.getRemindersForExport()).single.id,
        'old-reminder',
      );
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  test(
    'stale scheduler mappings are rejected and restore marker remains',
    () async {
      await reminders.withDatabase(
        (db) => db.update(
          'reminders',
          {'scheduled_at': DateTime.utc(2035).millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: ['old-reminder'],
        ),
      );
      final staleRepository = _PausedReminderRepository(dataSource: reminders);
      final staleScheduler = ReminderNotificationScheduler(
        repository: staleRepository,
        dataSource: reminders,
        notifications: notifications,
        permissions: _Permissions(),
        tasks: TaskRepositoryImpl(dataSource: tasks),
        notes: NoteRepositoryImpl(dataSource: notes),
        restoreReconciliation: RestoreNotificationReconciliation(tasks),
        platform: TargetPlatform.android,
        clock: () => DateTime.utc(2030),
      );
      final running = staleScheduler.synchronizeReportingFailures();
      final rejected = expectLater(running, throwsA(isA<StaleDataException>()));
      await staleRepository.started.future;
      try {
        final validation = const BackupValidator().validate(
          jsonEncode(backup()),
        );
        final staged = await staging.prepare(validation.document!);
        await BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ).apply(staged.id);
        final mappings = await reminders.getNotificationMappings();
        staleRepository.resume.complete();
        await rejected;
        final after = await reminders.getNotificationMappings();
        expect(after.reminders, mappings.reminders);
        expect(after.occurrences, mappings.occurrences);
        expect(
          await RestoreNotificationReconciliation(tasks).pending(),
          isNotNull,
        );
        await staging.delete(staged.id);
      } finally {
        if (!staleRepository.resume.isCompleted) {
          staleRepository.resume.complete();
        }
        await rejected;
      }
    },
  );

  test(
    'retries a committed restore after restart and notification failure',
    () async {
      expect(
        (await container.read(tasksProvider.future)).single.id,
        'old-task',
      );
      notifications.failSchedule = true;
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(backup()));
      expect(result.status, BackupRestoreStatus.pending);
      expect(result.error, isNotNull);
      expect((await container.read(tasksProvider.future)).single.id, 't1');
      expect(
        (await container.read(tasksProvider.future)).single.categoryId,
        'c1',
      );
      expect(
        (await container.read(tasksProvider.future)).single.repeatType.name,
        'weekly',
      );
      expect((await container.read(categoriesProvider.future)).single.id, 'c1');
      expect(
        (await container.read(archivedNotesProvider.future)).single.isPinned,
        isTrue,
      );
      final restoredReminders = await container.read(remindersProvider.future);
      expect(
        restoredReminders.singleWhere((item) => item.id == 'r2').relatedItemId,
        'n1',
      );
      final restoredSettings = await container.read(
        userSettingsProvider.future,
      );
      expect(restoredSettings.onboardingStage.name, 'taskReview');
      expect(restoredSettings.firstWeekStartDate, DateTime.utc(2025, 3, 30));
      expect((await analytics.getHistory()).single.id, '2025-03-30');
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      expect(notifications.canceled, [1000000000, 1000000001]);
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      expect(notifications.cancelAllCalls, 0);

      await database.close();
      await database.initialize();
      expect((await tasks.getTasksForExport()).single.id, 't1');
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      notifications.failSchedule = false;
      final restartedScheduler = makeScheduler();
      await restartedScheduler.reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      await restartedScheduler.reconcilePendingRestore();
      await restartedScheduler.synchronize();
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test(
    'current v2 completes and uses its nonconflicting notification ID',
    () async {
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(backup(mappings: true)));
      expect(result.status, BackupRestoreStatus.complete);
      expect(result.error, isNull);
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, [1000000100]);
      expect(notifications.pending.keys, containsAll([42, 1000000100]));
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test('reopens after commit before reconciliation and resumes it', () async {
    final document = const BackupValidator()
        .validate(jsonEncode(backup(mappings: true)))
        .document!;
    final prepared = await staging.prepare(document);
    await BackupRestoreTransactionService.forTesting(
      staging: staging,
      database: database,
    ).apply(prepared.id);
    await staging.delete(prepared.id);
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    expect(notifications.canceled, isEmpty);
    await database.close();
    await database.initialize();
    expect((await tasks.getTasksForExport()).single.id, 't1');
    await makeScheduler().reconcilePendingRestore();
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
    expect(notifications.scheduled, [1000000100]);
    expect(notifications.pending[42]!.payload, 'foreign-payload');
    expect(notifications.cancelAllCalls, 0);
  });

  test('v1 and corrupt input leave data and notifications untouched', () async {
    final orchestrator = container.read(backupRestoreOrchestratorProvider);
    final v1 = await orchestrator.restore(jsonEncode(fixtures.v1Fixture()));
    expect(v1.status, BackupRestoreStatus.notCommitted);
    final invalid = await orchestrator.restore('{');
    expect(invalid.status, BackupRestoreStatus.notCommitted);
    expect((await tasks.getTasksForExport()).single.id, 'old-task');
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
    expect(notifications.canceled, isEmpty);
    expect(notifications.scheduled, isEmpty);
  });

  test('unverifiable native state retains the marker on every retry', () async {
    notifications.durableVerified = false;
    final result = await container
        .read(backupRestoreOrchestratorProvider)
        .restore(jsonEncode(backup()));
    expect(result.status, BackupRestoreStatus.pending);
    expect(result.error, isA<StateError>());
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    expect(notifications.pendingReads, 1);
    expect(notifications.canceled, isEmpty);
    expect(notifications.scheduled, isEmpty);
    final scheduled = List<int>.of(notifications.scheduled);
    await expectLater(
      makeScheduler().reconcilePendingRestore(),
      throwsStateError,
    );
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    expect(notifications.scheduled, scheduled);
    expect(notifications.canceled, isEmpty);
    expect(notifications.pending[42]!.payload, 'foreign-payload');
    expect(notifications.cancelAllCalls, 0);
  });

  test(
    'invisible native ID collisions remain untouched after restart',
    () async {
      notifications.durableVerified = false;
      notifications.pending.remove(1000000000);
      notifications.durablePending = {
        1000000000: const PendingNotificationRequest(
          1000000000,
          'Foreign old ID',
          '',
          'foreign-old',
        ),
        1000000100: const PendingNotificationRequest(
          1000000100,
          'Foreign restored ID',
          '',
          'foreign-restored',
        ),
      };

      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(backup(mappings: true)));
      expect(result.status, BackupRestoreStatus.pending);
      expect(result.error, isA<StateError>());
      expect(notifications.cancelCalls, 0);
      expect(notifications.scheduled, isEmpty);
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );

      await database.close();
      database = NuvoraDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(root.path, NuvoraDatabase.filename),
      );
      tasks = SQLiteTaskDataSource(sharedDatabase: database);
      reminders = SQLiteReminderDataSource(sharedDatabase: database);
      settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
      await database.initialize();

      await expectLater(
        makeScheduler().reconcilePendingRestore(),
        throwsStateError,
      );
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      expect(notifications.cancelCalls, 0);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.durablePending![1000000000]!.payload, 'foreign-old');
      expect(
        notifications.durablePending![1000000100]!.payload,
        'foreign-restored',
      );
      expect(notifications.cancelAllCalls, 0);
    },
  );

  for (final mismatch in [false, true]) {
    test(
      mismatch
          ? 'an inconsistent pending query retains the marker'
          : 'a failed pending query retains the marker',
      () async {
        if (mismatch) {
          notifications.omitPendingAt = 2;
        } else {
          notifications.failPendingAt = 2;
        }
        final result = await container
            .read(backupRestoreOrchestratorProvider)
            .restore(jsonEncode(backup()));
        expect(result.status, BackupRestoreStatus.pending);
        expect(result.error, isNotNull);
        expect(
          await RestoreNotificationReconciliation(tasks).pending(),
          isNotNull,
        );
        final scheduled = List<int>.of(notifications.scheduled);
        notifications.failPendingAt = null;
        notifications.omitPendingAt = null;
        await makeScheduler().reconcilePendingRestore();
        expect(
          await RestoreNotificationReconciliation(tasks).pending(),
          isNull,
        );
        expect(notifications.scheduled, scheduled);
        expect(notifications.pending[42]!.payload, 'foreign-payload');
        expect(notifications.cancelAllCalls, 0);
      },
    );
  }

  test(
    'plugin cache cannot substitute for durable notification state',
    () async {
      notifications.durablePending = {42: notifications.pending[42]!};
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(backup()));
      expect(result.status, BackupRestoreStatus.pending);
      expect(result.error, isA<StateError>());
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      expect(notifications.scheduled, hasLength(1));
      final scheduled = List<int>.of(notifications.scheduled);
      notifications.durablePending = null;
      await scheduler.reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, scheduled);
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test('startup timeout retains marker and serializes a later retry', () async {
    final service = BackupRestoreOrchestrator(
      staging: staging,
      transaction: BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
      ),
      scheduler: scheduler,
      setInProgress: (_) {},
      refreshState: () async => throw StateError('stop after commit'),
    );
    expect(
      (await service.restore(jsonEncode(backup()))).status,
      BackupRestoreStatus.pending,
    );
    notifications.cancelStarted = Completer<void>();
    notifications.allowCancel = Completer<void>();
    final startup = scheduler.initializeForStartup(
      timeout: const Duration(milliseconds: 100),
    );
    await notifications.cancelStarted!.future;
    await expectLater(startup, throwsA(isA<TimeoutException>()));
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    final afterLateCompletion = scheduler.runSerialized(
      () async => (
        marker: await RestoreNotificationReconciliation(tasks).pending(),
        scheduled: List<int>.of(notifications.scheduled),
      ),
    );
    final retry = scheduler.reconcilePendingRestore();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(notifications.cancelCalls, 1);
    notifications.allowCancel!.complete();
    final late = await afterLateCompletion;
    expect(late.marker, isNotNull);
    expect(late.scheduled, isEmpty);
    await retry;
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
    expect(notifications.pending[42]!.payload, 'foreign-payload');
    expect(notifications.cancelAllCalls, 0);
  });

  test(
    'startup initialization timeout keeps later operations queued',
    () async {
      notifications.allowInitialize = Completer<void>();
      final startup = scheduler.initializeForStartup(
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(startup, throwsA(isA<TimeoutException>()));
      var started = false;
      final next = scheduler.runSerialized(() async => started = true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(started, isFalse);
      notifications.allowInitialize!.complete();
      await next;
      expect(started, isTrue);
    },
  );

  test(
    'a late native schedule keeps the marker and is reused on retry',
    () async {
      final service = BackupRestoreOrchestrator(
        staging: staging,
        transaction: BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ),
        scheduler: scheduler,
        setInProgress: (_) {},
        refreshState: () async => throw StateError('stop after commit'),
      );
      expect(
        (await service.restore(jsonEncode(backup()))).status,
        BackupRestoreStatus.pending,
      );
      notifications.scheduleStarted = Completer<void>();
      notifications.allowSchedule = Completer<void>();
      final startup = scheduler.initializeForStartup(
        timeout: const Duration(milliseconds: 100),
      );
      await notifications.scheduleStarted!.future;
      await expectLater(startup, throwsA(isA<TimeoutException>()));
      final afterLateCompletion = scheduler.runSerialized(
        () async => (
          marker: await RestoreNotificationReconciliation(tasks).pending(),
          scheduled: List<int>.of(notifications.scheduled),
        ),
      );
      notifications.allowSchedule!.complete();
      final late = await afterLateCompletion;
      expect(late.marker, isNotNull);
      expect(late.scheduled, hasLength(1));
      await scheduler.reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, late.scheduled);
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test(
    'a foreign notification occupying an old ID is never canceled',
    () async {
      notifications.pending[1000000000] = const PendingNotificationRequest(
        1000000000,
        'Foreign collision',
        '',
        'foreign-payload',
      );
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(backup()));
      expect(result.status, BackupRestoreStatus.complete);
      expect(notifications.canceled, isNot(contains(1000000000)));
      expect(notifications.pending[1000000000]!.payload, 'foreign-payload');
      expect(notifications.scheduled.single, isNot(1000000000));
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test('a second restore cannot replace a pending reconciliation', () async {
    notifications.failCancel = true;
    final orchestrator = container.read(backupRestoreOrchestratorProvider);
    final first = await orchestrator.restore(jsonEncode(backup()));
    expect(first.status, BackupRestoreStatus.pending);
    final marker = await RestoreNotificationReconciliation(tasks).pending();
    final second = await orchestrator.restore(
      jsonEncode(backup(mappings: true)),
    );
    expect(second.status, BackupRestoreStatus.notCommitted);
    final after = await RestoreNotificationReconciliation(tasks).pending();
    expect(after!.previousIds, marker!.previousIds);
    expect((await tasks.getTasksForExport()).single.id, 't1');
    expect(notifications.cancelAllCalls, 0);
  });

  test('failed cancellation leaves the marker for a retry', () async {
    notifications.failCancel = true;
    final result = await container
        .read(backupRestoreOrchestratorProvider)
        .restore(jsonEncode(backup()));
    expect(result.status, BackupRestoreStatus.pending);
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    expect(notifications.pending[1000000000], isNotNull);
    notifications.failCancel = false;
    await makeScheduler().reconcilePendingRestore();
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
    expect(notifications.scheduled, hasLength(1));
    expect(notifications.pending[42]!.payload, 'foreign-payload');
    expect(notifications.cancelAllCalls, 0);
  });

  test(
    'partial scheduling resumes without duplicating successful reminders',
    () async {
      final input = backup();
      final data = input['data'] as Map<String, dynamic>;
      final second = (data['reminders'] as List)[1] as Map<String, dynamic>;
      second
        ..['isActive'] = true
        ..['relatedItemId'] = null
        ..['scheduledAt'] = '2035-01-02T10:00:00.000Z';
      notifications.failAfter = 1;
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(input));
      expect(result.status, BackupRestoreStatus.pending);
      expect(notifications.scheduled, hasLength(1));
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      final firstId = notifications.scheduled.single;
      final cancellationsBeforeRetry = List<int>.of(notifications.canceled);
      await database.close();
      database = NuvoraDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(root.path, NuvoraDatabase.filename),
      );
      tasks = SQLiteTaskDataSource(sharedDatabase: database);
      reminders = SQLiteReminderDataSource(sharedDatabase: database);
      settings = SQLiteSettingsLocalDataSource(sharedDatabase: database);
      await database.initialize();
      notifications.failAfter = null;
      final restarted = makeScheduler();
      await restarted.reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, hasLength(2));
      expect(notifications.scheduled.toSet(), hasLength(2));
      expect(notifications.canceled, cancellationsBeforeRetry);
      expect(notifications.pending[firstId], isNotNull);
      await restarted.reconcilePendingRestore();
      await restarted.synchronize();
      expect(notifications.scheduled, hasLength(2));
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test(
    'recurring occurrences recover after a partial scheduling failure',
    () async {
      final input = backup();
      final data = input['data'] as Map<String, dynamic>;
      final reminder =
          (data['reminders'] as List).first as Map<String, dynamic>;
      reminder['relatedItemId'] = 't1';
      for (var id = 10; id < 70; id++) {
        notifications.pending[id] = PendingNotificationRequest(
          id,
          'Foreign $id',
          '',
          'foreign-payload',
        );
      }
      notifications.failAfter = 1;
      final iosScheduler = makeScheduler(platform: TargetPlatform.iOS);
      final service = BackupRestoreOrchestrator(
        staging: staging,
        transaction: BackupRestoreTransactionService.forTesting(
          staging: staging,
          database: database,
        ),
        scheduler: iosScheduler,
        setInProgress: (_) {},
        refreshState: () async {},
      );
      final result = await service.restore(jsonEncode(input));
      expect(result.status, BackupRestoreStatus.pending);
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.pending.length, 60);
      notifications.failAfter = null;
      await iosScheduler.reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      final pending = Map<int, PendingNotificationRequest>.of(
        notifications.pending,
      );
      expect(pending.length, 64);
      expect(
        pending.values.where((item) => item.payload != 'foreign-payload'),
        hasLength(4),
      );
      final scheduleCount = notifications.scheduled.length;
      final cancelCount = notifications.canceled.length;
      await iosScheduler.reconcilePendingRestore();
      await iosScheduler.synchronize();
      expect(notifications.scheduled.length, scheduleCount);
      expect(notifications.canceled.length, cancelCount);
      expect(notifications.pending.keys.toSet(), pending.keys.toSet());
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test(
    'retry after marker deletion fails keeps correct notifications',
    () async {
      final input = backup(mappings: true);
      final data = input['data'] as Map<String, dynamic>;
      final reminder =
          (data['reminders'] as List).first as Map<String, dynamic>;
      reminder['id'] = 'old-reminder';
      final mappings = data['notificationMappings'] as Map<String, dynamic>;
      ((mappings['reminders'] as List).single as Map<String, dynamic>)
        ..['reminderId'] = 'old-reminder'
        ..['notificationId'] = 1000000000;
      final control = await databaseFactoryFfi.openDatabase(
        p.join(root.path, NuvoraDatabase.filename),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await control.execute('''
        CREATE TRIGGER fail_marker_delete
        BEFORE DELETE ON restore_notification_reconciliation
        BEGIN SELECT RAISE(FAIL, 'injected marker failure'); END
      ''');
      final result = await container
          .read(backupRestoreOrchestratorProvider)
          .restore(jsonEncode(input));
      expect(result.status, BackupRestoreStatus.pending);
      expect(
        await RestoreNotificationReconciliation(tasks).pending(),
        isNotNull,
      );
      expect(notifications.scheduled, [1000000000]);
      final canceled = List<int>.of(notifications.canceled);
      await control.execute('DROP TRIGGER fail_marker_delete');
      await control.close();

      await makeScheduler().reconcilePendingRestore();
      expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
      expect(notifications.scheduled, [1000000000]);
      expect(notifications.canceled, canceled);
      expect(notifications.pending[42]!.payload, 'foreign-payload');
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test('a state refresh failure keeps the committed restore blocked', () async {
    var blocked = false;
    final service = BackupRestoreOrchestrator(
      staging: staging,
      transaction: BackupRestoreTransactionService.forTesting(
        staging: staging,
        database: database,
      ),
      scheduler: scheduler,
      setInProgress: (value) => blocked = value,
      refreshState: () async => throw StateError('refresh failed'),
    );
    final result = await service.restore(jsonEncode(backup()));
    expect(result.status, BackupRestoreStatus.pending);
    expect(result.error, isNotNull);
    expect(blocked, isTrue);
    expect((await tasks.getTasksForExport()).single.id, 't1');
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNotNull);
    expect(notifications.canceled, isEmpty);
  });

  test('restore waits for in-flight scheduler operations', () async {
    notifications.cancelStarted = Completer<void>();
    notifications.allowCancel = Completer<void>();
    final ongoing = scheduler.synchronize();
    await notifications.cancelStarted!.future;
    var finished = false;
    final restoring = container
        .read(backupRestoreOrchestratorProvider)
        .restore(jsonEncode(backup()))
        .then((result) {
          finished = true;
          return result;
        });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(finished, isFalse);
    expect((await tasks.getTasksForExport()).single.id, 'old-task');
    expect(await RestoreNotificationReconciliation(tasks).pending(), isNull);
    notifications.allowCancel!.complete();
    await ongoing;
    expect((await restoring).status, BackupRestoreStatus.complete);
    expect((await tasks.getTasksForExport()).single.id, 't1');
  });
}
