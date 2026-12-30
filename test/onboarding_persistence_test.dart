import 'dart:async';
import 'dart:io';

import 'support/sqlite_test_access.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/onboarding/application/onboarding_recovery_provider.dart';
import 'package:nuvora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:nuvora/features/onboarding/presentation/screens/first_task_screen.dart';
import 'package:nuvora/features/onboarding/presentation/screens/first_reminder_screen.dart';
import 'package:nuvora/features/onboarding/presentation/widgets/first_week_panel.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/data/datasources/reminder_local_datasource.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/data/datasources/task_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:nuvora/services/permission_service.dart';

import 'support/noop_insights_snapshot_controller.dart';
import 'support/empty_note_repository.dart';

class _SettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings(language: 'es');
  Completer<UserSettings>? load;
  bool failRead = false;
  bool failWrite = false;
  int? failOnWriteNumber;
  int writes = 0;
  Completer<void>? writeGate;

  @override
  Future<UserSettings> getSettings() async {
    if (failRead) throw const SettingsStorageException('Read failed');
    return load == null ? settings : load!.future;
  }

  @override
  Future<void> saveSettings(UserSettings value) async {
    writes++;
    await writeGate?.future;
    if (failWrite || writes == failOnWriteNumber) {
      throw const SettingsStorageException('Write failed');
    }
    settings = value;
  }
}

class _TaskDataSource extends Fake implements TaskDataSource {
  final tasks = <Task>[];
  bool failWrite = false;
  bool failRead = false;

  @override
  Future<void> createTask(Task task, {int? expectedDataGeneration}) async {
    if (failWrite) throw StateError('Task write failed');
    tasks.add(task);
  }

  @override
  Future<List<Task>> getTasks() async {
    if (failRead) throw StateError('Task read failed');
    return List.of(tasks);
  }

  @override
  Future<List<Task>> getActiveTasks() async => List.of(tasks);

  @override
  Future<List<Task>> getArchivedTasks() async => [];
}

class _ReminderDataSource extends Fake implements ReminderDataSource {
  final reminders = <Reminder>[];
  bool failWrite = false;
  bool failRead = false;

  @override
  Future<void> createReminder(
    Reminder reminder, {
    int? expectedDataGeneration,
  }) async {
    if (failWrite) throw StateError('Reminder write failed');
    reminders.add(reminder);
  }

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) async {
    if (failRead) throw StateError('Reminder read failed');
    return List.of(reminders);
  }

  @override
  Future<Reminder?> getReminderById(String reminderId) async {
    for (final reminder in reminders) {
      if (reminder.id == reminderId) return reminder;
    }
    return null;
  }
}

class _Scheduler extends Fake implements ReminderNotificationScheduler {
  bool fail = false;
  int reports = 0;
  final synchronizationForces = <bool>[];

  @override
  Future<void> synchronize({bool forceReschedule = false}) async {
    synchronizationForces.add(forceReschedule);
  }

  @override
  Future<void> synchronizeReportingFailures() async {
    reports++;
    if (fail) throw StateError('Scheduling failed');
  }
}

class _PermissionService extends Fake implements PermissionService {
  NotificationPermissionStatus value = NotificationPermissionStatus.unsupported;
  NotificationPermissionStatus? requestResult;
  int requests = 0;

  @override
  Future<NotificationPermissionStatus> status() async => value;

  @override
  bool canRequest(NotificationPermissionStatus status) =>
      status == NotificationPermissionStatus.notDetermined ||
      status == NotificationPermissionStatus.denied ||
      status == NotificationPermissionStatus.unknown;

  @override
  Future<NotificationPermissionStatus> request() async {
    requests++;
    value = requestResult ?? value;
    return value;
  }
}

ProviderContainer _container(
  SettingsRepository repository, {
  TaskDataSource? taskDataSource,
  ReminderDataSource? reminderDataSource,
  _Scheduler? scheduler,
  _PermissionService? permissions,
}) => ProviderContainer(
  overrides: [
    settingsRepositoryProvider.overrideWithValue(repository),
    taskControllerProvider.overrideWithValue(
      TaskController(
        repository: TaskRepositoryImpl(
          dataSource: taskDataSource ?? _TaskDataSource(),
        ),
      ),
    ),
    reminderControllerProvider.overrideWithValue(
      ReminderController(
        repository: ReminderRepositoryImpl(
          dataSource: reminderDataSource ?? _ReminderDataSource(),
        ),
      ),
    ),
    reminderNotificationSchedulerProvider.overrideWithValue(
      scheduler ?? _Scheduler(),
    ),
    permissionServiceProvider.overrideWithValue(
      permissions ?? _PermissionService(),
    ),
    noteControllerProvider.overrideWithValue(
      NoteController(repository: EmptyNoteRepository()),
    ),
    insightsSnapshotControllerProvider.overrideWithValue(
      NoopInsightsSnapshotController(),
    ),
    categoriesProvider.overrideWith((ref) async => []),
    notesProvider.overrideWith((ref) async => []),
    activeNotesProvider.overrideWith((ref) async => []),
    archivedNotesProvider.overrideWith((ref) async => []),
    allNotesProvider.overrideWith((ref) async => []),
  ],
);

Future<void> _localizedPageBack(WidgetTester tester) async {
  final context = tester.element(find.byType(TextFormField).first);
  final label = MaterialLocalizations.of(context).backButtonTooltip;
  await tester.tap(find.byTooltip(label));
}

Finder _onboardingText(String english, String spanish) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is Text && (widget.data == english || widget.data == spanish),
    );

Finder _onboardingTextContaining(String english, String spanish) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          (widget.data?.contains(english) == true ||
              widget.data?.contains(spanish) == true),
    );

Finder _onboardingTooltip(String english, String spanish) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
          (widget.message == english || widget.message == spanish),
    );

Future<void> _reachReminder(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(_onboardingText('Skip', 'Omitir'));
  await tester.pumpAndSettle();
  await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
  await tester.pumpAndSettle();
}

Future<void> _openReminderForm(WidgetTester tester) async {
  await tester.ensureVisible(
    _onboardingText('Create my first reminder', 'Crear mi primer recordatorio'),
  );
  await tester.tap(
    _onboardingText('Create my first reminder', 'Crear mi primer recordatorio'),
  );
  await tester.pumpAndSettle();
}

Future<void> _saveReminder(WidgetTester tester, String title) async {
  await tester.enterText(find.byType(TextFormField).first, title);
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

class _SqliteRecoveryFixture {
  _SqliteRecoveryFixture(this.directory) {
    settingsPath = p.join(directory.path, 'settings.db');
    taskPath = p.join(directory.path, 'tasks.db');
    reminderPath = p.join(directory.path, 'reminders.db');
    open();
  }

  final Directory directory;
  late final String settingsPath;
  late final String taskPath;
  late final String reminderPath;
  late SQLiteSettingsLocalDataSource settings;
  late SQLiteTaskDataSource tasks;
  late SQLiteReminderDataSource reminders;
  late ProviderContainer container;

  void open() {
    settings = SQLiteSettingsLocalDataSource(databasePath: settingsPath);
    tasks = SQLiteTaskDataSource(databasePath: taskPath);
    reminders = SQLiteReminderDataSource(databasePath: reminderPath);
    container = _container(
      SettingsRepositoryImpl(dataSource: settings),
      taskDataSource: tasks,
      reminderDataSource: reminders,
    );
  }

  Future<void> close() async {
    container.dispose();
    await (await settings.db).close();
    await (await tasks.db).close();
    await (await reminders.db).close();
  }

  Future<void> restart() async {
    await close();
    open();
  }

  Future<void> dispose() async {
    await close();
    await databaseFactoryFfi.deleteDatabase(settingsPath);
    await databaseFactoryFfi.deleteDatabase(taskPath);
    await databaseFactoryFfi.deleteDatabase(reminderPath);
    await directory.delete();
  }
}

Task _recoveryTask() => Task(
  id: 'temporary',
  title: 'Recovery task',
  createdAt: DateTime(2025),
  isCompleted: false,
  priority: Priority.medium,
  repeatType: RepeatType.none,
);

Reminder _recoveryReminder({String? taskId}) => Reminder(
  id: 'temporary',
  title: 'Recovery reminder',
  scheduledAt: DateTime(2030),
  type: ReminderType.task,
  isActive: true,
  relatedItemId: taskId,
  createdAt: DateTime(2025),
);

void main() {
  testWidgets('initial permission check does not force rescheduling', (
    tester,
  ) async {
    final scheduler = _Scheduler();
    final container = _container(
      _SettingsRepository(),
      scheduler: scheduler,
      permissions: _PermissionService()
        ..value = NotificationPermissionStatus.granted,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(scheduler.synchronizationForces, [false]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(scheduler.synchronizationForces, [false, true]);
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'SQLite recovery respects deleted, archived and inactive entities',
    () async {
      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_deleted_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        final oldTaskId =
            (await fixture.settings.getSettings()).onboardingTaskId!;
        await fixture.tasks.deleteTask(oldTaskId);
        await fixture.restart();

        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.task,
        );
        expect(await fixture.tasks.getTasks(), isEmpty);
        await (await fixture.settings.db).execute('''
          CREATE TRIGGER reject_replacement BEFORE INSERT ON user_settings
          BEGIN SELECT RAISE(ABORT, 'replacement failed'); END
        ''');
        await expectLater(
          fixture.container
              .read(onboardingCreationProvider)
              .createTask(_recoveryTask()),
          throwsA(isA<SettingsStorageException>()),
        );
        await fixture.restart();
        expect(
          (await fixture.settings.getSettings()).onboardingTaskId,
          oldTaskId,
        );
        expect(await fixture.tasks.getTasks(), isEmpty);
        await (await fixture.settings.db).execute(
          'DROP TRIGGER reject_replacement',
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        final taskId = (await fixture.settings.getSettings()).onboardingTaskId!;
        expect(taskId, isNot(oldTaskId));
        final allTasks = await fixture.tasks.getTasksForExport();
        expect(allTasks, hasLength(2));
        expect(
          allTasks.singleWhere((task) => task.id == oldTaskId).deletedAt,
          isNotNull,
        );
        final activeTask = allTasks.singleWhere((task) => task.id == taskId);
        await fixture.tasks.updateTask(activeTask.copyWith(archived: true));
        await fixture.restart();

        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.reminder,
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        expect((await fixture.tasks.getTasksForExport()), hasLength(2));
        expect((await fixture.tasks.getTasks()).single.archived, isTrue);

        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        final oldReminderId =
            (await fixture.settings.getSettings()).onboardingReminderId!;
        await fixture.reminders.deleteReminder(oldReminderId);
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).reminderExists,
          isFalse,
        );
        await (await fixture.settings.db).execute('''
          CREATE TRIGGER reject_replacement BEFORE INSERT ON user_settings
          BEGIN SELECT RAISE(ABORT, 'replacement failed'); END
        ''');
        await expectLater(
          fixture.container
              .read(onboardingCreationProvider)
              .createReminder(_recoveryReminder(taskId: taskId)),
          throwsA(isA<SettingsStorageException>()),
        );
        await fixture.restart();
        expect(
          (await fixture.settings.getSettings()).onboardingReminderId,
          oldReminderId,
        );
        expect(await fixture.reminders.getReminders(), isEmpty);
        await (await fixture.settings.db).execute(
          'DROP TRIGGER reject_replacement',
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        final reminderId =
            (await fixture.settings.getSettings()).onboardingReminderId!;
        expect(reminderId, isNot(oldReminderId));
        final allReminders = await fixture.reminders.getRemindersForExport();
        expect(allReminders, hasLength(2));
        expect(
          allReminders
              .singleWhere((reminder) => reminder.id == oldReminderId)
              .deletedAt,
          isNotNull,
        );
        expect(
          allReminders
              .singleWhere((reminder) => reminder.id == reminderId)
              .relatedItemId,
          taskId,
        );
        await fixture.reminders.setReminderActive(
          reminderId: reminderId,
          isActive: false,
        );
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).reminderExists,
          isTrue,
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        expect(await fixture.reminders.getRemindersForExport(), hasLength(2));
        expect(
          (await fixture.reminders.getReminderById(reminderId))!.isActive,
          isFalse,
        );
        final inactive = (await fixture.reminders.getReminderById(reminderId))!;
        await fixture.reminders.updateReminder(
          inactive.copyWith(archived: true),
        );
        await fixture.restart();
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        final archived = (await fixture.reminders.getReminderById(reminderId))!;
        expect(archived.archived, isTrue);
        expect(archived.isActive, isFalse);
        expect(await fixture.reminders.getRemindersForExport(), hasLength(2));
      } finally {
        await fixture.dispose();
      }
    },
  );

  test(
    'SQLite recovery retries failed writes across separate databases',
    () async {
      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_failures_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateSettings(
              language: 'es',
              accentColor: AccentColorPreference.violet,
            );
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await (await fixture.tasks.db).execute('''
        CREATE TRIGGER reject_task BEFORE INSERT ON tasks
        BEGIN SELECT RAISE(ABORT, 'task write failed'); END
      ''');
        await expectLater(
          fixture.container
              .read(onboardingCreationProvider)
              .createTask(_recoveryTask()),
          throwsA(isA<Exception>()),
        );
        final taskId = (await fixture.settings.getSettings()).onboardingTaskId!;
        expect(await fixture.tasks.getTasks(), isEmpty);
        await fixture.restart();
        expect((await fixture.settings.getSettings()).onboardingTaskId, taskId);
        await (await fixture.tasks.db).execute('DROP TRIGGER reject_task');
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());

        await (await fixture.settings.db).execute('''
        CREATE TRIGGER reject_progress BEFORE INSERT ON user_settings
        BEGIN SELECT RAISE(ABORT, 'settings write failed'); END
      ''');
        await expectLater(
          fixture.container.read(onboardingCreationProvider).finishTaskStep(),
          throwsA(isA<SettingsStorageException>()),
        );
        expect(
          (await fixture.settings.getSettings()).onboardingStage,
          OnboardingStage.task,
        );
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.reminder,
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        expect(await fixture.tasks.getTasks(), hasLength(1));
        await (await fixture.settings.db).execute(
          'DROP TRIGGER reject_progress',
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .finishTaskStep();

        await (await fixture.reminders.db).execute('''
        CREATE TRIGGER reject_reminder BEFORE INSERT ON reminders
        BEGIN SELECT RAISE(ABORT, 'reminder write failed'); END
      ''');
        await expectLater(
          fixture.container
              .read(onboardingCreationProvider)
              .createReminder(_recoveryReminder(taskId: taskId)),
          throwsA(isA<Exception>()),
        );
        final reminderId =
            (await fixture.settings.getSettings()).onboardingReminderId!;
        expect(await fixture.reminders.getReminders(), isEmpty);
        await fixture.restart();
        expect(
          (await fixture.settings.getSettings()).onboardingReminderId,
          reminderId,
        );
        await (await fixture.reminders.db).execute(
          'DROP TRIGGER reject_reminder',
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));

        await (await fixture.settings.db).execute('''
        CREATE TRIGGER reject_completion BEFORE INSERT ON user_settings
        BEGIN SELECT RAISE(ABORT, 'completion write failed'); END
      ''');
        await expectLater(
          fixture.container.read(onboardingCreationProvider).finishOnboarding(),
          throwsA(isA<SettingsStorageException>()),
        );
        expect(
          (await fixture.settings.getSettings()).hasCompletedOnboarding,
          isFalse,
        );
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).reminderExists,
          isTrue,
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        expect(await fixture.reminders.getReminders(), hasLength(1));
        expect(
          (await fixture.reminders.getReminders()).single.relatedItemId,
          taskId,
        );
        await (await fixture.settings.db).execute(
          'DROP TRIGGER reject_completion',
        );
        await fixture.container
            .read(onboardingCreationProvider)
            .finishOnboarding();
        await fixture.restart();
        final settings = await fixture.settings.getSettings();
        final now = DateTime.now();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(
          settings.firstWeekStartDate,
          DateTime.utc(now.year, now.month, now.day),
        );
        expect(settings.language, 'es');
        expect(settings.accentColor, AccentColorPreference.violet);
        expect(settings.onboardingTaskId, taskId);
        expect(settings.onboardingReminderId, reminderId);
      } finally {
        await fixture.dispose();
      }
    },
  );

  test(
    'skipping missing entities after restart preserves deleted rows',
    () async {
      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_skip_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        final taskId = (await fixture.settings.getSettings()).onboardingTaskId!;
        await fixture.tasks.deleteTask(taskId);
        await fixture.restart();
        await fixture.container
            .read(onboardingCreationProvider)
            .finishTaskStep();
        var settings = await fixture.settings.getSettings();
        expect(settings.onboardingStage, OnboardingStage.reminder);
        expect(settings.onboardingTaskId, isNull);
        expect(
          (await fixture.tasks.getTasksForExport()).single.deletedAt,
          isNotNull,
        );

        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder());
        final reminderId =
            (await fixture.settings.getSettings()).onboardingReminderId!;
        await fixture.reminders.deleteReminder(reminderId);
        await fixture.restart();
        await fixture.container
            .read(onboardingCreationProvider)
            .finishOnboarding();
        await fixture.restart();
        settings = await fixture.settings.getSettings();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.onboardingReminderId, isNull);
        expect(
          (await fixture.reminders.getRemindersForExport()).single.deletedAt,
          isNotNull,
        );
      } finally {
        await fixture.dispose();
      }
    },
  );

  test('SQLite read failures do not skip or complete onboarding', () async {
    sqfliteFfiInit();
    final fixture = _SqliteRecoveryFixture(
      await Directory.systemTemp.createTemp('onboarding_read_failure_'),
    );
    try {
      await fixture.container.read(userSettingsProvider.future);
      await fixture.container
          .read(userSettingsProvider.notifier)
          .updateOnboardingProgress(stage: OnboardingStage.task);
      final taskId = await fixture.container
          .read(userSettingsProvider.notifier)
          .reserveOnboardingEntity(task: true);
      await (await fixture.tasks.db).execute(
        'ALTER TABLE tasks RENAME TO unavailable_tasks',
      );
      await expectLater(
        fixture.container.read(onboardingCreationProvider).finishTaskStep(),
        throwsA(isA<Exception>()),
      );
      await fixture.restart();
      var settings = await fixture.settings.getSettings();
      expect(settings.onboardingStage, OnboardingStage.task);
      expect(settings.onboardingTaskId, taskId);
      await (await fixture.tasks.db).execute(
        'ALTER TABLE unavailable_tasks RENAME TO tasks',
      );
      await fixture.container.read(onboardingCreationProvider).finishTaskStep();
      final reminderId = await fixture.container
          .read(userSettingsProvider.notifier)
          .reserveOnboardingEntity(task: false);
      await (await fixture.reminders.db).execute(
        'ALTER TABLE reminders RENAME TO unavailable_reminders',
      );
      await expectLater(
        fixture.container.read(onboardingCreationProvider).finishOnboarding(),
        throwsA(isA<Exception>()),
      );
      await fixture.restart();
      settings = await fixture.settings.getSettings();
      expect(settings.hasCompletedOnboarding, isFalse);
      expect(settings.onboardingReminderId, reminderId);
      await (await fixture.reminders.db).execute(
        'ALTER TABLE unavailable_reminders RENAME TO reminders',
      );
      await fixture.container
          .read(onboardingCreationProvider)
          .finishOnboarding();
      expect(
        (await fixture.settings.getSettings()).hasCompletedOnboarding,
        isTrue,
      );
    } finally {
      await fixture.dispose();
    }
  });

  testWidgets('resumes pending reservations, returns from forms and skips', (
    tester,
  ) async {
    await tester.runAsync(() async {
      Future<void> pumpUntil(Finder finder) async {
        for (var attempt = 0; attempt < 200; attempt++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (finder.evaluate().isNotEmpty) {
            await tester.pump(const Duration(seconds: 1));
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        fail('Timed out waiting for $finder');
      }

      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_skip_forms_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .reserveOnboardingEntity(task: true);
        await fixture.restart();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
        );
        expect(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
          findsOneWidget,
        );
        await tester.tap(
          _onboardingText('Create my first task', 'Crear mi primera tarea'),
        );
        await pumpUntil(find.byType(TextFormField));
        await _localizedPageBack(tester);
        await pumpUntil(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
        );
        expect(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
          findsOneWidget,
        );
        await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
        await pumpUntil(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
        );
        expect(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
          findsOneWidget,
        );
        expect((await fixture.settings.getSettings()).onboardingTaskId, isNull);

        await fixture.container
            .read(userSettingsProvider.notifier)
            .reserveOnboardingEntity(task: false);
        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.restart();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
        );
        expect(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
          findsOneWidget,
        );
        await tester.ensureVisible(
          _onboardingText(
            'Create my first reminder',
            'Crear mi primer recordatorio',
          ),
        );
        await tester.tap(
          _onboardingText(
            'Create my first reminder',
            'Crear mi primer recordatorio',
          ),
        );
        await pumpUntil(find.byType(TextFormField));
        await _localizedPageBack(tester);
        await pumpUntil(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
        );
        expect(
          _onboardingText('Remember what matters', 'Recuerda lo importante'),
          findsOneWidget,
        );
        await tester.ensureVisible(
          _onboardingText('Skip reminder', 'Omitir recordatorio'),
        );
        await tester.tap(
          _onboardingText('Skip reminder', 'Omitir recordatorio'),
        );
        await pumpUntil(find.byType(AppShell));
        expect(find.byType(AppShell), findsOneWidget);
        final settings = await fixture.settings.getSettings();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.onboardingReminderId, isNull);
        expect(await fixture.tasks.getTasksForExport(), isEmpty);
        expect(await fixture.reminders.getRemindersForExport(), isEmpty);

        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.restart();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(find.byType(AppShell));
        expect(find.byType(AppShell), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.dispose();
      }
    });
  });

  testWidgets('back navigation survives SQLite restarts without duplicates', (
    tester,
  ) async {
    await tester.runAsync(() async {
      Future<void> pumpUntil(Finder finder) async {
        for (var attempt = 0; attempt < 200; attempt++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (finder.evaluate().isNotEmpty) {
            await tester.pump(const Duration(seconds: 1));
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        fail('Timed out waiting for $finder');
      }

      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_back_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        final taskId = (await fixture.settings.getSettings()).onboardingTaskId!;
        await fixture.container
            .read(onboardingCreationProvider)
            .finishTaskStep();
        await fixture.container
            .read(onboardingCreationProvider)
            .createReminder(_recoveryReminder(taskId: taskId));
        final reminderId =
            (await fixture.settings.getSettings()).onboardingReminderId!;
        final savedTask = (await fixture.tasks.getTasks()).single;
        final savedReminder = (await fixture.reminders.getReminders()).single;
        await fixture.restart();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(
          _onboardingText(
            'Your reminder is ready',
            'Tu recordatorio está listo',
          ),
        );
        await tester.tap(
          _onboardingTooltip('Back to first task', 'Volver a la primera tarea'),
        );
        await pumpUntil(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
        );
        var settings = await fixture.settings.getSettings();
        expect(settings.onboardingStage, OnboardingStage.taskReview);
        expect(settings.onboardingTaskId, taskId);
        expect(settings.onboardingReminderId, reminderId);

        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.restart();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
        );
        expect(_onboardingText('Continue', 'Continuar'), findsOneWidget);
        await tester.tap(_onboardingText('Continue', 'Continuar'));
        await pumpUntil(
          _onboardingText(
            'Your reminder is ready',
            'Tu recordatorio está listo',
          ),
        );
        expect(
          (await fixture.settings.getSettings()).onboardingStage,
          OnboardingStage.reminder,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.restart();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(
          _onboardingText(
            'Your reminder is ready',
            'Tu recordatorio está listo',
          ),
        );
        await tester.binding.handlePopRoute();
        await pumpUntil(
          _onboardingText('Start with one task', 'Empieza con una tarea'),
        );
        await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
        await pumpUntil(
          _onboardingText(
            'Your reminder is ready',
            'Tu recordatorio está listo',
          ),
        );
        expect(await fixture.tasks.getTasksForExport(), hasLength(1));
        final reminders = await fixture.reminders.getRemindersForExport();
        expect(reminders, hasLength(1));
        expect(reminders.single.id, reminderId);
        expect(reminders.single.relatedItemId, taskId);
        await tester.tap(
          _onboardingText('Finish setup', 'Terminar configuración'),
        );
        await pumpUntil(find.byType(AppShell));

        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.restart();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: fixture.container,
            child: const MyApp(),
          ),
        );
        await pumpUntil(find.byType(AppShell));
        settings = await fixture.settings.getSettings();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.onboardingTaskId, taskId);
        expect(settings.onboardingReminderId, reminderId);
        expect(await fixture.tasks.getTasksForExport(), hasLength(1));
        expect(await fixture.reminders.getRemindersForExport(), hasLength(1));
        expect(
          (await fixture.tasks.getTasks()).single.updatedAt,
          savedTask.updatedAt,
        );
        expect(
          (await fixture.reminders.getReminders()).single.updatedAt,
          savedReminder.updatedAt,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.dispose();
      }
    });
  });

  testWidgets('back is retryable after a settings write failure', (
    tester,
  ) async {
    final settings = _SettingsRepository()
      ..settings = const UserSettings(onboardingStage: OnboardingStage.reminder)
      ..failWrite = true;
    final container = _container(settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      _onboardingTooltip('Back to first task', 'Volver a la primera tarea'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(
      _onboardingText(
        'Could not save progress. Please try again.',
        'No se pudo guardar el progreso. Inténtalo de nuevo.',
      ),
      findsOneWidget,
    );
    expect(settings.settings.onboardingStage, OnboardingStage.reminder);
    settings.failWrite = false;
    await tester.tap(
      _onboardingTooltip('Back to first task', 'Volver a la primera tarea'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(settings.settings.onboardingStage, OnboardingStage.taskReview);
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
  });

  test(
    'reviewing a partially saved task preserves recovery after restart',
    () async {
      sqfliteFfiInit();
      final fixture = _SqliteRecoveryFixture(
        await Directory.systemTemp.createTemp('onboarding_review_partial_'),
      );
      try {
        await fixture.container.read(userSettingsProvider.future);
        await fixture.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        final taskId = (await fixture.settings.getSettings()).onboardingTaskId;
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.reminder,
        );
        await fixture.container
            .read(userSettingsProvider.notifier)
            .returnToOnboardingTask();
        await fixture.restart();
        final recovery = await fixture.container.read(
          onboardingRecoveryProvider.future,
        );
        expect(recovery.stage, OnboardingStage.taskReview);
        expect(recovery.taskExists, isTrue);
        expect(recovery.taskId, taskId);
        await fixture.container
            .read(onboardingCreationProvider)
            .createTask(_recoveryTask());
        expect(await fixture.tasks.getTasksForExport(), hasLength(1));
        await fixture.container
            .read(onboardingCreationProvider)
            .finishTaskStep();
        await fixture.restart();
        expect(
          (await fixture.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.reminder,
        );
      } finally {
        await fixture.dispose();
      }
    },
  );

  test('a task saved during review is reused after interruption', () async {
    sqfliteFfiInit();
    final fixture = _SqliteRecoveryFixture(
      await Directory.systemTemp.createTemp('onboarding_review_create_'),
    );
    try {
      await fixture.container.read(userSettingsProvider.future);
      await fixture.container
          .read(userSettingsProvider.notifier)
          .updateOnboardingProgress(stage: OnboardingStage.reminder);
      await fixture.container
          .read(userSettingsProvider.notifier)
          .returnToOnboardingTask();
      await fixture.container
          .read(onboardingCreationProvider)
          .createTask(_recoveryTask());
      final taskId = (await fixture.settings.getSettings()).onboardingTaskId;
      await fixture.restart();
      final recovery = await fixture.container.read(
        onboardingRecoveryProvider.future,
      );
      expect(recovery.stage, OnboardingStage.taskReview);
      expect(recovery.taskExists, isTrue);
      expect(recovery.taskId, taskId);
      await fixture.container
          .read(onboardingCreationProvider)
          .createTask(_recoveryTask());
      expect(await fixture.tasks.getTasksForExport(), hasLength(1));
      await fixture.container.read(onboardingCreationProvider).finishTaskStep();
      await fixture.container
          .read(onboardingCreationProvider)
          .finishOnboarding();
      await fixture.restart();
      expect(
        (await fixture.settings.getSettings()).hasCompletedOnboarding,
        isTrue,
      );
      expect((await fixture.settings.getSettings()).onboardingTaskId, taskId);
    } finally {
      await fixture.dispose();
    }
  });

  test(
    'recovers reserved task and reminder across SQLite interruptions',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp(
        'onboarding_recovery_',
      );
      final settingsPath = p.join(directory.path, 'settings.db');
      final taskPath = p.join(directory.path, 'tasks.db');
      final reminderPath = p.join(directory.path, 'reminders.db');

      ({
        ProviderContainer container,
        SQLiteSettingsLocalDataSource settings,
        SQLiteTaskDataSource tasks,
        SQLiteReminderDataSource reminders,
      })
      open() {
        final settings = SQLiteSettingsLocalDataSource(
          databasePath: settingsPath,
        );
        final tasks = SQLiteTaskDataSource(databasePath: taskPath);
        final reminders = SQLiteReminderDataSource(databasePath: reminderPath);
        return (
          container: ProviderContainer(
            overrides: [
              settingsRepositoryProvider.overrideWithValue(
                SettingsRepositoryImpl(dataSource: settings),
              ),
              taskControllerProvider.overrideWithValue(
                TaskController(
                  repository: TaskRepositoryImpl(dataSource: tasks),
                ),
              ),
              reminderControllerProvider.overrideWithValue(
                ReminderController(
                  repository: ReminderRepositoryImpl(dataSource: reminders),
                ),
              ),
            ],
          ),
          settings: settings,
          tasks: tasks,
          reminders: reminders,
        );
      }

      Future<void> close(
        ({
          ProviderContainer container,
          SQLiteSettingsLocalDataSource settings,
          SQLiteTaskDataSource tasks,
          SQLiteReminderDataSource reminders,
        })
        session,
      ) async {
        session.container.dispose();
        await (await session.settings.db).close();
        await (await session.tasks.db).close();
        await (await session.reminders.db).close();
      }

      var session = open();
      try {
        await session.container.read(userSettingsProvider.future);
        await session.container
            .read(userSettingsProvider.notifier)
            .updateSettings(
              language: 'es',
              accentColor: AccentColorPreference.violet,
            );
        await session.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(
              stage: OnboardingStage.welcome,
              welcomePage: 2,
            );
        await close(session);

        session = open();
        var settings = await session.container.read(
          userSettingsProvider.future,
        );
        expect(settings.onboardingStage, OnboardingStage.welcome);
        expect(settings.onboardingWelcomePage, 2);
        expect(settings.language, 'es');
        expect(settings.accentColor, AccentColorPreference.violet);
        await session.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(stage: OnboardingStage.task);
        await session.container
            .read(userSettingsProvider.notifier)
            .updateOnboardingProgress(
              stage: OnboardingStage.welcome,
              welcomePage: 1,
            );
        expect(
          (await session.settings.getSettings()).onboardingStage,
          OnboardingStage.task,
        );
        final task = Task(
          id: 'temporary',
          title: 'First task',
          createdAt: DateTime(2025),
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        );
        final settingsDb = await session.settings.db;
        await settingsDb.execute('''
          CREATE TRIGGER reject_reservation BEFORE INSERT ON user_settings
          BEGIN SELECT RAISE(ABORT, 'settings write failed'); END
        ''');
        await expectLater(
          session.container.read(onboardingCreationProvider).createTask(task),
          throwsA(isA<SettingsStorageException>()),
        );
        expect(await session.tasks.getTasks(), isEmpty);
        await settingsDb.execute('DROP TRIGGER reject_reservation');
        final taskId = await session.container
            .read(userSettingsProvider.notifier)
            .reserveOnboardingEntity(task: true);
        await close(session);

        session = open();
        expect(
          (await session.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.task,
        );
        expect(await session.tasks.getTasks(), isEmpty);
        await session.container
            .read(onboardingCreationProvider)
            .createTask(task);
        expect((await session.settings.getSettings()).onboardingTaskId, taskId);
        await close(session);

        session = open();
        expect(
          (await session.container.read(
            onboardingRecoveryProvider.future,
          )).stage,
          OnboardingStage.reminder,
        );
        await session.container
            .read(onboardingCreationProvider)
            .createTask(task);
        expect(await session.tasks.getTasks(), hasLength(1));
        final reminderId = await session.container
            .read(userSettingsProvider.notifier)
            .reserveOnboardingEntity(task: false);
        await close(session);

        session = open();
        final pendingReminder = await session.container.read(
          onboardingRecoveryProvider.future,
        );
        expect(pendingReminder.stage, OnboardingStage.reminder);
        expect(pendingReminder.reminderExists, isFalse);
        expect(await session.reminders.getReminders(), isEmpty);
        final reminder = Reminder(
          id: 'temporary',
          title: 'First reminder',
          scheduledAt: DateTime(2030),
          type: ReminderType.task,
          isActive: true,
          relatedItemId: taskId,
          createdAt: DateTime(2025),
        );
        await session.container
            .read(onboardingCreationProvider)
            .createReminder(reminder);
        expect(
          (await session.settings.getSettings()).onboardingReminderId,
          reminderId,
        );
        await close(session);

        session = open();
        final recovery = await session.container.read(
          onboardingRecoveryProvider.future,
        );
        expect(recovery.stage, OnboardingStage.reminder);
        expect(recovery.reminderExists, isTrue);
        await session.container
            .read(onboardingCreationProvider)
            .createReminder(reminder);
        final reminders = await session.reminders.getReminders();
        expect(reminders, hasLength(1));
        expect(reminders.single.id, reminderId);
        expect(reminders.single.relatedItemId, taskId);
        await session.container
            .read(userSettingsProvider.notifier)
            .completeOnboarding(now: DateTime(2025, 6, 8));
        await close(session);

        session = open();
        settings = await session.container.read(userSettingsProvider.future);
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.firstWeekStartDate, DateTime.utc(2025, 6, 8));
        expect(settings.onboardingTaskId, taskId);
        expect(settings.onboardingReminderId, reminderId);
        expect(await session.tasks.getTasks(), hasLength(1));
        expect(await session.reminders.getReminders(), hasLength(1));
      } finally {
        await close(session);
        await databaseFactoryFfi.deleteDatabase(settingsPath);
        await databaseFactoryFfi.deleteDatabase(taskPath);
        await databaseFactoryFfi.deleteDatabase(reminderPath);
        await directory.delete();
      }
    },
  );

  test(
    'legacy settings migration leaves other module databases intact',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp(
        'legacy_modules_',
      );
      final paths = [
        p.join(directory.path, 'tasks.db'),
        p.join(directory.path, 'categories.db'),
        p.join(directory.path, 'notes.db'),
        p.join(directory.path, 'reminders.db'),
        p.join(directory.path, 'settings.db'),
      ];
      final tasks = SQLiteTaskDataSource(databasePath: paths[0]);
      final categories = SQLiteCategoryDataSource(databasePath: paths[1]);
      final notes = SQLiteNoteDataSource(databasePath: paths[2]);
      final reminders = SQLiteReminderDataSource(databasePath: paths[3]);
      final sources = <SqliteDatasourceBase>[
        tasks,
        categories,
        notes,
        reminders,
      ];
      final date = DateTime.utc(2025);
      await categories.createCategory(const Category(id: 'c1', name: 'Work'));
      await tasks.createTask(
        Task(
          id: 't1',
          title: 'Task',
          createdAt: date,
          isCompleted: false,
          priority: Priority.medium,
          categoryId: 'c1',
          repeatType: RepeatType.none,
        ),
      );
      await notes.createNote(
        Note(
          id: 'n1',
          title: 'Note',
          content: 'Content',
          createdAt: date,
          isPinned: true,
        ),
      );
      await reminders.createReminder(
        Reminder(
          id: 'r1',
          title: 'Reminder',
          scheduledAt: date,
          relatedItemId: 't1',
          type: ReminderType.task,
          isActive: true,
          createdAt: date,
        ),
      );
      final original = <List<Map<String, Object?>>>[];
      for (final source in sources) {
        original.add(await (await source.db).query(source.tableName));
      }

      final old = await databaseFactoryFfi.openDatabase(
        paths[4],
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY,
              notifications_enabled INTEGER NOT NULL,
              language TEXT NOT NULL,
              theme_mode TEXT NOT NULL,
              accent_color TEXT NOT NULL
            )
          ''');
            await db.insert('user_settings', {
              'id': 1,
              'notifications_enabled': 0,
              'language': 'es',
              'theme_mode': 'dark',
              'accent_color': 'violet',
            });
          },
        ),
      );
      await old.close();
      final settings = SQLiteSettingsLocalDataSource(databasePath: paths[4]);
      try {
        expect((await settings.getSettings()).hasCompletedOnboarding, isTrue);
        for (var index = 0; index < sources.length; index++) {
          expect(
            await (await sources[index].db).query(sources[index].tableName),
            original[index],
          );
        }
      } finally {
        await (await settings.db).close();
        for (final source in sources) {
          await (await source.db).close();
        }
        for (final path in paths) {
          await databaseFactoryFfi.deleteDatabase(path);
        }
        await directory.delete();
      }
    },
  );

  test('task, reminder and completion persist across SQLite reopen', () async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_first_task_',
    );
    final taskPath = p.join(directory.path, 'tasks.db');
    final settingsPath = p.join(directory.path, 'settings.db');
    final reminderPath = p.join(directory.path, 'reminders.db');
    final taskSource = SQLiteTaskDataSource(databasePath: taskPath);
    final settingsSource = SQLiteSettingsLocalDataSource(
      databasePath: settingsPath,
    );
    final reminderSource = SQLiteReminderDataSource(databasePath: reminderPath);
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepositoryImpl(dataSource: settingsSource),
        ),
      ],
    );
    try {
      await container.read(userSettingsProvider.future);
      await container
          .read(userSettingsProvider.notifier)
          .updateUserGoal(UserGoalSelection(goal: UserGoal.organizeTasks));
      await TaskController(
        repository: TaskRepositoryImpl(dataSource: taskSource),
      ).createTask(
        Task(
          id: 'first-task',
          title: 'Persisted first task',
          createdAt: DateTime(2025),
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        ),
      );
      await ReminderController(
        repository: ReminderRepositoryImpl(dataSource: reminderSource),
      ).createReminder(
        Reminder(
          id: 'first-reminder',
          title: 'Persisted reminder',
          scheduledAt: DateTime(2030),
          type: ReminderType.task,
          isActive: true,
          relatedItemId: 'first-task',
          createdAt: DateTime(2025),
        ),
      );
      await container
          .read(userSettingsProvider.notifier)
          .completeOnboarding(now: DateTime(2025, 6, 8, 15));
      await (await taskSource.db).close();
      await (await settingsSource.db).close();
      await (await reminderSource.db).close();
      final reopenedTasks = SQLiteTaskDataSource(databasePath: taskPath);
      final reopenedSettings = SQLiteSettingsLocalDataSource(
        databasePath: settingsPath,
      );
      final reopenedReminders = SQLiteReminderDataSource(
        databasePath: reminderPath,
      );
      try {
        expect(
          (await reopenedTasks.getTasks()).single.title,
          'Persisted first task',
        );
        final settings = await reopenedSettings.getSettings();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.firstWeekStartDate, DateTime.utc(2025, 6, 8));
        expect(settings.userGoal?.goal, UserGoal.organizeTasks);
        final reminder = (await reopenedReminders.getReminders()).single;
        expect(reminder.title, 'Persisted reminder');
        expect(reminder.relatedItemId, 'first-task');
      } finally {
        await (await reopenedTasks.db).close();
        await (await reopenedSettings.db).close();
        await (await reopenedReminders.db).close();
      }
    } finally {
      container.dispose();
      await databaseFactoryFfi.deleteDatabase(taskPath);
      await databaseFactoryFfi.deleteDatabase(settingsPath);
      await databaseFactoryFfi.deleteDatabase(reminderPath);
      await directory.delete();
    }
  });

  testWidgets('waits for settings, persists skip and restores on restart', (
    tester,
  ) async {
    final repository = _SettingsRepository()..load = Completer<UserSettings>();
    final first = _container(repository);
    addTearDown(first.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: first, child: const MyApp()),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Cargando ajustes'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);

    repository.load!.complete(repository.settings);
    repository.load = null;
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(_onboardingText('Skip', 'Omitir'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    expect(repository.settings.firstWeekStartDate, isNotNull);
    expect(repository.settings.language, 'es');

    final restarted = _container(repository);
    addTearDown(restarted.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('restores the saved welcome page', (tester) async {
    final settings = _SettingsRepository()
      ..settings = const UserSettings(
        onboardingStage: OnboardingStage.welcome,
        onboardingWelcomePage: 2,
      );
    final container = _container(settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(
      _onboardingText('Track your productivity', 'Sigue tu productividad'),
      findsOneWidget,
    );
    expect(_onboardingText('Start', 'Comenzar'), findsOneWidget);
  });

  testWidgets('language changes retain welcome progress and survive restart', (
    tester,
  ) async {
    final repository = _SettingsRepository();
    final container = _container(repository);
    addTearDown(container.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Te damos la bienvenida a Nuvora'), findsOneWidget);
    expect(find.bySemanticsLabel('Página 1 de 3'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Organiza tu vida'), findsOneWidget);
    expect(find.bySemanticsLabel('Página 2 de 3'), findsOneWidget);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(language: 'en');
    await tester.pumpAndSettle();
    expect(find.text('Organize your life'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    expect(repository.settings.onboardingWelcomePage, 1);
    expect(repository.settings.language, 'en');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Track your productivity'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);

    final restarted = _container(repository);
    addTearDown(restarted.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Track your productivity'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(repository.settings.onboardingWelcomePage, 2);
    expect(repository.settings.language, 'en');
    semantics.dispose();
  });

  for (final language in ['es', 'en']) {
    testWidgets('onboarding stages and save errors are localized in $language', (
      tester,
    ) async {
      final spanish = language == 'es';
      final repository = _SettingsRepository()
        ..settings = UserSettings(language: language);
      final permissions = _PermissionService()
        ..value = NotificationPermissionStatus.denied;
      final container = _container(repository, permissions: permissions);
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(spanish ? 'Omitir' : 'Skip'));
      await tester.pumpAndSettle();
      expect(
        find.text(spanish ? 'Empieza con una tarea' : 'Start with one task'),
        findsOneWidget,
      );
      await tester.tap(
        find.text(spanish ? 'Omitir por ahora' : 'Skip for now'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(spanish ? 'Recuerda lo importante' : 'Remember what matters'),
        findsOneWidget,
      );
      expect(
        find.text(
          spanish
              ? 'El permiso de notificaciones del dispositivo está denegado. Aun así, puedes guardar recordatorios.'
              : 'Device notifications are denied. You can still save reminders.',
        ),
        findsOneWidget,
      );
      expect(
        find.byTooltip(
          spanish ? 'Volver a la primera tarea' : 'Back to first task',
        ),
        findsOneWidget,
      );
      repository.failWrite = true;
      final skip = find.text(spanish ? 'Omitir recordatorio' : 'Skip reminder');
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await tester.pumpAndSettle();
      expect(
        find.text(
          spanish
              ? 'No se pudo guardar el progreso. Inténtalo de nuevo.'
              : 'Could not save progress. Please try again.',
        ),
        findsOneWidget,
      );
      expect(repository.settings.hasCompletedOnboarding, isFalse);
      repository.failWrite = false;
      ScaffoldMessenger.of(tester.element(skip)).hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await tester.pumpAndSettle();
      expect(repository.settings.hasCompletedOnboarding, isTrue);
    });

    testWidgets('reminder completion is localized in $language', (
      tester,
    ) async {
      final container = _container(_SettingsRepository());
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FirstReminderScreen(
              initialReminderCreated: true,
              onFinish: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          language == 'es'
              ? 'Tu recordatorio está listo'
              : 'Your reminder is ready',
        ),
        findsOneWidget,
      );
      expect(
        find.text(language == 'es' ? 'Terminar configuración' : 'Finish setup'),
        findsOneWidget,
      );
    });
  }

  for (final scenario in [
    'task saved',
    'task missing',
    'reminder saved',
    'reminder missing',
  ]) {
    testWidgets('restores $scenario from SQLite on startup', (tester) async {
      sqfliteFfiInit();
      late Directory directory;
      late String settingsPath;
      late String taskPath;
      late String reminderPath;
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp('onboarding_ui_');
        settingsPath = p.join(directory.path, 'settings.db');
        taskPath = p.join(directory.path, 'tasks.db');
        reminderPath = p.join(directory.path, 'reminders.db');
      });
      final settings = SQLiteSettingsLocalDataSource(
        databasePath: settingsPath,
      );
      final tasks = SQLiteTaskDataSource(databasePath: taskPath);
      final reminders = SQLiteReminderDataSource(databasePath: reminderPath);
      final reminderStage = scenario.startsWith('reminder');
      final container = _container(
        SettingsRepositoryImpl(dataSource: settings),
        taskDataSource: tasks,
        reminderDataSource: reminders,
      );
      try {
        await tester.runAsync(() async {
          await settings.saveSettings(
            UserSettings(
              onboardingStage: reminderStage
                  ? OnboardingStage.reminder
                  : OnboardingStage.task,
              onboardingTaskId: 'onboarding-task',
              onboardingReminderId: reminderStage
                  ? 'onboarding-reminder'
                  : null,
            ),
          );
          if (scenario == 'task saved') {
            await tasks.createTask(
              Task(
                id: 'onboarding-task',
                title: 'Saved task',
                createdAt: DateTime(2025),
                isCompleted: false,
                priority: Priority.medium,
                repeatType: RepeatType.none,
              ),
            );
          }
          if (scenario == 'reminder saved') {
            await reminders.createReminder(
              Reminder(
                id: 'onboarding-reminder',
                title: 'Saved reminder',
                scheduledAt: DateTime(2030),
                type: ReminderType.task,
                isActive: true,
                createdAt: DateTime(2025),
              ),
            );
          }
          await container.read(userSettingsProvider.future);
          await container.read(onboardingRecoveryProvider.future);
          await container.read(activeTasksProvider.future);
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const MyApp()),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(FirstTaskScreen),
          scenario == 'task missing' ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(FirstReminderScreen),
          scenario == 'task missing' ? findsNothing : findsOneWidget,
        );
        expect(
          _onboardingText(
            'Your reminder is ready',
            'Tu recordatorio está listo',
          ),
          scenario == 'reminder saved' ? findsOneWidget : findsNothing,
        );
        if (scenario == 'reminder missing') {
          expect(
            _onboardingText(
              'Create my first reminder',
              'Crear mi primer recordatorio',
            ),
            findsOneWidget,
          );
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.runAsync(() async {
          await (await settings.db).close();
          await (await tasks.db).close();
          await (await reminders.db).close();
          await databaseFactoryFfi.deleteDatabase(settingsPath);
          await databaseFactoryFfi.deleteDatabase(taskPath);
          await databaseFactoryFfi.deleteDatabase(reminderPath);
          await directory.delete();
        });
      }
    });
  }

  testWidgets('recovery read errors do not restart onboarding', (tester) async {
    final settings = _SettingsRepository()
      ..settings = const UserSettings(
        onboardingStage: OnboardingStage.task,
        onboardingTaskId: 'reserved-task',
      );
    final tasks = _TaskDataSource()..failRead = true;
    final container = _container(settings, taskDataSource: tasks);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(
      _onboardingText(
        'Could not recover onboarding.',
        'No se pudo recuperar la configuración inicial.',
      ),
      findsOneWidget,
    );
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(AppShell), findsNothing);
    expect(tasks.tasks, isEmpty);
    tasks.failRead = false;
    await tester.tap(_onboardingText('Try again', 'Inténtalo de nuevo'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(tasks.tasks, isEmpty);
  });

  for (final scenario in [
    'new',
    'legacy',
    'completed',
    'ambiguous legacy marker',
    'migration failure',
    'invalid onboarding state',
    'unreadable database',
  ]) {
    testWidgets('SQLite startup routes $scenario settings correctly', (
      tester,
    ) async {
      sqfliteFfiInit();
      late Directory directory;
      late String path;
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp('startup_settings_');
        path = p.join(directory.path, 'settings.db');
        if (scenario == 'unreadable database') {
          await File(path).writeAsString('not a SQLite database');
        } else if (scenario == 'legacy' || scenario == 'migration failure') {
          final old = await databaseFactoryFfi.openDatabase(
            path,
            options: OpenDatabaseOptions(
              version: 3,
              onCreate: (db, version) async {
                await db.execute('''
                  CREATE TABLE user_settings (
                    id INTEGER PRIMARY KEY,
                    notifications_enabled INTEGER NOT NULL,
                    language TEXT NOT NULL,
                    theme_mode TEXT NOT NULL,
                    accent_color TEXT NOT NULL
                  )
                ''');
                await db.insert('user_settings', {
                  'id': 1,
                  'notifications_enabled': 0,
                  'language': 'es',
                  'theme_mode': 'dark',
                  'accent_color': 'violet',
                });
                if (scenario == 'migration failure') {
                  await db.execute('''
                    CREATE TRIGGER reject_update BEFORE UPDATE ON user_settings
                    BEGIN SELECT RAISE(ABORT, 'migration failed'); END
                  ''');
                }
              },
            ),
          );
          await old.close();
        } else if (scenario == 'completed' ||
            scenario == 'ambiguous legacy marker' ||
            scenario == 'invalid onboarding state') {
          final old = SQLiteSettingsLocalDataSource(databasePath: path);
          await old.saveSettings(
            UserSettings(
              hasCompletedOnboarding: scenario != 'ambiguous legacy marker',
              language: 'es',
            ),
          );
          if (scenario == 'ambiguous legacy marker') {
            await (await old.db).execute(
              'ALTER TABLE user_settings ADD COLUMN dark_mode INTEGER NOT NULL DEFAULT 0',
            );
          } else if (scenario == 'invalid onboarding state') {
            await (await old.db).execute(
              'PRAGMA ignore_check_constraints = ON',
            );
            await (await old.db).update('user_settings', {
              'has_completed_onboarding': 2,
            });
          }
          await (await old.db).close();
        }
      });

      final source = SQLiteSettingsLocalDataSource(databasePath: path);
      final container = _container(SettingsRepositoryImpl(dataSource: source));
      try {
        await tester.runAsync(() async {
          if (scenario == 'migration failure' ||
              scenario == 'invalid onboarding state' ||
              scenario == 'unreadable database') {
            await expectLater(
              container.read(userSettingsProvider.future),
              throwsA(isA<SettingsStorageException>()),
            );
          } else {
            final settings = await container.read(userSettingsProvider.future);
            if (!settings.hasCompletedOnboarding) {
              await container.read(onboardingRecoveryProvider.future);
            }
          }
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const MyApp()),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(OnboardingScreen),
          scenario == 'new' || scenario == 'ambiguous legacy marker'
              ? findsOneWidget
              : findsNothing,
        );
        expect(
          find.byType(AppShell),
          scenario == 'legacy' || scenario == 'completed'
              ? findsOneWidget
              : findsNothing,
        );
        expect(
          find.text('No se pudieron cargar los ajustes.'),
          scenario == 'migration failure' ||
                  scenario == 'invalid onboarding state' ||
                  scenario == 'unreadable database'
              ? findsOneWidget
              : findsNothing,
        );
        if (scenario == 'unreadable database') {
          await tester.runAsync(() async {
            expect(await File(path).readAsString(), 'not a SQLite database');
          });
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.runAsync(() async {
          if (scenario != 'migration failure' &&
              scenario != 'unreadable database') {
            await (await source.db).close();
          }
          await databaseFactoryFfi.deleteDatabase(path);
          await directory.delete();
        });
      }
    });
  }

  testWidgets('read and write failures are visible and retryable', (
    tester,
  ) async {
    final repository = _SettingsRepository()..failRead = true;
    final container = _container(repository);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se pudieron cargar los ajustes.'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    repository.failRead = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(_onboardingText('Skip', 'Omitir'));
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    repository.failWrite = true;
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(
      _onboardingText(
        'Could not save progress. Please try again.',
        'No se pudo guardar el progreso. Inténtalo de nuevo.',
      ),
      findsOneWidget,
    );
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    repository.failWrite = false;
    ScaffoldMessenger.of(
      tester.element(_onboardingText('Skip reminder', 'Omitir recordatorio')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('finishing the last page persists completion', (tester) async {
    final repository = _SettingsRepository();
    final container = _container(repository);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 2; index++) {
      await tester.tap(_onboardingText('Continue', 'Continuar'));
      await tester.pumpAndSettle();
    }
    await tester.tap(_onboardingText('Start', 'Comenzar'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('welcome preferences persist through setup and restart', (
    tester,
  ) async {
    final repository = _SettingsRepository();
    final container = _container(repository);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 2; index++) {
      await tester.tap(_onboardingText('Continue', 'Continuar'));
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(
      _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
    );
    await tester.tap(
      _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Oscuro'));
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rosa'));
    await tester.tap(find.text('Rosa'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
    expect(repository.settings.themePreference, ThemePreference.dark);
    expect(repository.settings.accentColor, AccentColorPreference.rose);

    await tester.tap(_onboardingText('Start', 'Comenzar'));
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isTrue);

    final restarted = _container(repository);
    addTearDown(restarted.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
    expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
    expect(repository.settings.themePreference, ThemePreference.dark);
    expect(repository.settings.accentColor, AccentColorPreference.rose);
  });

  testWidgets('welcome preference save failures are visible and retryable', (
    tester,
  ) async {
    final repository = _SettingsRepository();
    final container = _container(repository);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 2; index++) {
      await tester.tap(_onboardingText('Continue', 'Continuar'));
      await tester.pumpAndSettle();
    }
    repository.failWrite = true;
    await tester.ensureVisible(
      _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
    );
    await tester.tap(
      _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
    );
    await tester.pump();
    expect(
      _onboardingText(
        'Could not save your goal.',
        'No se pudo guardar tu objetivo.',
      ),
      findsOneWidget,
    );
    expect(repository.settings.userGoal, isNull);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    repository.failWrite = false;
    await tester.tap(
      _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
    );
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
  });

  testWidgets('welcome respects reduced motion when advancing', (tester) async {
    final container = _container(_SettingsRepository());
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: OnboardingScreen(onComplete: () {}, onSkip: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher).first)
          .duration,
      Duration.zero,
    );
    await tester.tap(_onboardingText('Continue', 'Continuar'));
    await tester.pump();
    expect(
      _onboardingText('Organize your life', 'Organiza tu vida'),
      findsOneWidget,
    );
  });

  testWidgets('welcome preferences fit narrow screens with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final theme in [ThemePreference.light, ThemePreference.dark]) {
      final repository = _SettingsRepository()
        ..settings = UserSettings(themePreference: theme);
      final container = _container(repository);
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pumpAndSettle();
      for (var index = 0; index < 2; index++) {
        await tester.tap(_onboardingText('Continue', 'Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(
        _onboardingText('Manage my reminders', 'Gestionar mis recordatorios'),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(
              _onboardingText(
                'Manage my reminders',
                'Gestionar mis recordatorios',
              ),
            )
            .height,
        greaterThan(0),
      );
      await tester.ensureVisible(find.text('Rose'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('creates a task, preserves preferences and restores the app', (
    tester,
  ) async {
    final repository = _SettingsRepository()
      ..settings = UserSettings(
        language: 'es',
        accentColor: AccentColorPreference.violet,
        userGoal: UserGoalSelection(goal: UserGoal.organizeTasks),
      );
    final tasks = _TaskDataSource();
    final container = _container(repository, taskDataSource: tasks);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip', 'Omitir'));
    await tester.pumpAndSettle();
    await tester.tap(
      _onboardingText('Create my first task', 'Crear mi primera tarea'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'My first task');
    await tester.ensureVisible(find.byKey(const ValueKey('task-create-label')));
    await tester.tap(find.byKey(const ValueKey('task-create-label')));
    await tester.pumpAndSettle();
    expect(tasks.tasks.single.title, 'My first task');
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    final writesBeforeCompletion = repository.writes;
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    expect(repository.settings.userGoal?.goal, UserGoal.organizeTasks);
    expect(repository.settings.accentColor, AccentColorPreference.violet);
    expect(find.byType(AppShell), findsOneWidget);
    expect(
      find.byKey(const ValueKey('active-navigation-label-Home')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('navigation-destination-Tasks')),
    );
    await tester.pumpAndSettle();
    expect(find.text('My first task'), findsOneWidget);
    expect(repository.writes, writesBeforeCompletion + 1);

    final restarted = _container(repository, taskDataSource: tasks);
    addTearDown(restarted.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(FirstTaskScreen), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('navigation-destination-Tasks')),
    );
    await tester.pumpAndSettle();
    expect(find.text('My first task'), findsOneWidget);
  });

  testWidgets('cancel and task failure leave onboarding pending', (
    tester,
  ) async {
    final repository = _SettingsRepository();
    final tasks = _TaskDataSource()..failWrite = true;
    final container = _container(repository, taskDataSource: tasks);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip', 'Omitir'));
    await tester.pumpAndSettle();
    await tester.tap(
      _onboardingText('Create my first task', 'Crear mi primera tarea'),
    );
    await tester.pumpAndSettle();
    await _localizedPageBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.tap(
      _onboardingText('Create my first task', 'Crear mi primera tarea'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Retry task');
    await tester.ensureVisible(find.byKey(const ValueKey('task-create-label')));
    await tester.tap(find.byKey(const ValueKey('task-create-label')));
    await tester.pump();
    expect(find.text('No se pudo guardar la tarea'), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    expect(tasks.tasks, isEmpty);
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('task-create-label'))),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    tasks.failWrite = false;
    await tester.ensureVisible(find.byKey(const ValueKey('task-create-label')));
    await tester.tap(find.byKey(const ValueKey('task-create-label')));
    await tester.pumpAndSettle();
    expect(tasks.tasks.single.title, 'Retry task');
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
  });

  testWidgets(
    'a failed completion can retry without creating another reminder',
    (tester) async {
      final repository = _SettingsRepository();
      final tasks = _TaskDataSource();
      final reminders = _ReminderDataSource();
      final container = _container(
        repository,
        taskDataSource: tasks,
        reminderDataSource: reminders,
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(_onboardingText('Skip', 'Omitir'));
      await tester.pumpAndSettle();
      await tester.tap(
        _onboardingText('Create my first task', 'Crear mi primera tarea'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Saved task');
      await tester.ensureVisible(
        find.byKey(const ValueKey('task-create-label')),
      );
      await tester.tap(find.byKey(const ValueKey('task-create-label')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        _onboardingText(
          'Create my first reminder',
          'Crear mi primer recordatorio',
        ),
      );
      await tester.tap(
        _onboardingText(
          'Create my first reminder',
          'Crear mi primer recordatorio',
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Saved reminder',
      );
      repository.failOnWriteNumber = repository.writes + 2;
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(
        _onboardingText('Your reminder is ready', 'Tu recordatorio está listo'),
        findsOneWidget,
      );
      expect(
        _onboardingText(
          'Create my first reminder',
          'Crear mi primer recordatorio',
        ),
        findsNothing,
      );
      expect(repository.settings.hasCompletedOnboarding, isFalse);
      expect(tasks.tasks, hasLength(1));
      expect(reminders.reminders, hasLength(1));
      repository.failOnWriteNumber = null;
      await tester.tap(
        _onboardingTooltip('Back to first task', 'Volver a la primera tarea'),
      );
      await tester.pumpAndSettle();
      expect(_onboardingText('Continue', 'Continuar'), findsOneWidget);
      await tester.tap(_onboardingText('Continue', 'Continuar'));
      await tester.pumpAndSettle();
      expect(
        _onboardingText('Your reminder is ready', 'Tu recordatorio está listo'),
        findsOneWidget,
      );
      await tester.tap(
        _onboardingText('Finish setup', 'Terminar configuración'),
      );
      await tester.pumpAndSettle();
      expect(tasks.tasks, hasLength(1));
      expect(reminders.reminders, hasLength(1));
      expect(repository.settings.hasCompletedOnboarding, isTrue);
      expect(find.byType(AppShell), findsOneWidget);
    },
  );

  testWidgets(
    'creates a linked reminder and shows it in Calendar after restart',
    (tester) async {
      final settings = _SettingsRepository()
        ..settings = UserSettings(
          userGoal: UserGoalSelection(goal: UserGoal.organizeTasks),
          accentColor: AccentColorPreference.violet,
        );
      final tasks = _TaskDataSource();
      final reminders = _ReminderDataSource();
      final container = _container(
        settings,
        taskDataSource: tasks,
        reminderDataSource: reminders,
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(_onboardingText('Skip', 'Omitir'));
      await tester.pumpAndSettle();
      await tester.tap(
        _onboardingText('Create my first task', 'Crear mi primera tarea'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'My task');
      await tester.ensureVisible(
        find.byKey(const ValueKey('task-create-label')),
      );
      await tester.tap(find.byKey(const ValueKey('task-create-label')));
      await tester.pumpAndSettle();
      expect(settings.settings.hasCompletedOnboarding, isFalse);
      await tester.ensureVisible(
        _onboardingText('No linked task', 'Sin tarea vinculada'),
      );
      await tester.tap(
        _onboardingText('No linked task', 'Sin tarea vinculada'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('My task').last);
      await tester.pumpAndSettle();
      await _openReminderForm(tester);
      await _saveReminder(tester, 'Linked reminder');
      final reminder = reminders.reminders.single;
      expect(reminder.relatedItemId, tasks.tasks.single.id);
      expect(settings.settings.hasCompletedOnboarding, isTrue);
      expect(settings.settings.userGoal?.goal, UserGoal.organizeTasks);
      expect(settings.settings.accentColor, AccentColorPreference.violet);
      expect(find.byType(AppShell), findsOneWidget);
      expect(
        find.byKey(const ValueKey('active-navigation-label-Home')),
        findsOneWidget,
      );

      final restarted = _container(
        settings,
        taskDataSource: tasks,
        reminderDataSource: reminders,
      );
      addTearDown(restarted.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: restarted, child: const MyApp()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-more')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('more-destination-4')));
      await tester.pumpAndSettle();
      final date = reminder.scheduledAt;
      final day = find.byKey(
        ValueKey('calendar-date-${date.year}-${date.month}-${date.day}'),
      );
      await tester.ensureVisible(day);
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.text('Linked reminder'), findsOneWidget);
      expect(tasks.tasks, hasLength(1));
    },
  );

  testWidgets('cancel and save failure keep onboarding pending', (
    tester,
  ) async {
    final settings = _SettingsRepository();
    final reminders = _ReminderDataSource()..failWrite = true;
    final container = _container(settings, reminderDataSource: reminders);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await _reachReminder(tester);
    expect(
      _onboardingText(
        'No task needed: create a standalone reminder.',
        'No hace falta una tarea: crea un recordatorio independiente.',
      ),
      findsOneWidget,
    );
    await _openReminderForm(tester);
    await _localizedPageBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(settings.settings.hasCompletedOnboarding, isFalse);
    await _openReminderForm(tester);
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(find.text('El título es obligatorio'), findsOneWidget);
    await _saveReminder(tester, 'Standalone reminder');
    expect(find.text('No se pudo guardar el recordatorio'), findsOneWidget);
    expect(reminders.reminders, isEmpty);
    expect(settings.settings.hasCompletedOnboarding, isFalse);
    ScaffoldMessenger.of(
      tester.element(find.byType(ElevatedButton)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    reminders.failWrite = false;
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(reminders.reminders.single.relatedItemId, isNull);
    expect(settings.settings.hasCompletedOnboarding, isTrue);
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('scheduling failure keeps the reminder and warns on Home', (
    tester,
  ) async {
    final settings = _SettingsRepository();
    final reminders = _ReminderDataSource();
    final scheduler = _Scheduler()..fail = true;
    final container = _container(
      settings,
      reminderDataSource: reminders,
      scheduler: scheduler,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await _reachReminder(tester);
    await _openReminderForm(tester);
    await _saveReminder(tester, 'Reminder despite notification error');
    expect(reminders.reminders, hasLength(1));
    expect(settings.settings.hasCompletedOnboarding, isTrue);
    expect(find.byType(AppShell), findsOneWidget);
    expect(
      _onboardingTextContaining(
        'some notifications could not be scheduled',
        'no se pudieron programar algunas notificaciones',
      ),
      findsOneWidget,
    );
    expect(scheduler.reports, 1);
  });

  for (final status in [
    NotificationPermissionStatus.granted,
    NotificationPermissionStatus.denied,
    NotificationPermissionStatus.notDetermined,
    NotificationPermissionStatus.permanentlyDenied,
  ]) {
    testWidgets(
      'permission $status never blocks saving or requests automatically',
      (tester) async {
        final settings = _SettingsRepository();
        final reminders = _ReminderDataSource();
        final permissions = _PermissionService()..value = status;
        final container = _container(
          settings,
          reminderDataSource: reminders,
          permissions: permissions,
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const MyApp()),
        );
        await _reachReminder(tester);
        expect(permissions.requests, 0);
        if (status == NotificationPermissionStatus.granted) {
          expect(
            _onboardingText(
              'Device notifications are allowed.',
              'Las notificaciones del dispositivo están permitidas.',
            ),
            findsOneWidget,
          );
          expect(
            _onboardingText('Allow notifications', 'Permitir notificaciones'),
            findsNothing,
          );
        } else if (status == NotificationPermissionStatus.permanentlyDenied) {
          expect(
            _onboardingTextContaining(
              'Device notifications are blocked.',
              'Las notificaciones del dispositivo están bloqueadas.',
            ),
            findsOneWidget,
          );
          expect(
            _onboardingText('Allow notifications', 'Permitir notificaciones'),
            findsNothing,
          );
        } else {
          expect(
            _onboardingText('Allow notifications', 'Permitir notificaciones'),
            findsOneWidget,
          );
        }
        await _openReminderForm(tester);
        await _saveReminder(tester, 'Permission-independent reminder');
        expect(reminders.reminders, hasLength(1));
        expect(settings.settings.hasCompletedOnboarding, isTrue);
        expect(permissions.requests, 0);
      },
    );
  }

  testWidgets('permission is requested only after explicit action', (
    tester,
  ) async {
    final permissions = _PermissionService()
      ..value = NotificationPermissionStatus.notDetermined
      ..requestResult = NotificationPermissionStatus.denied;
    final settings = _SettingsRepository();
    final container = _container(settings, permissions: permissions);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await _reachReminder(tester);
    expect(permissions.requests, 0);
    await tester.ensureVisible(
      _onboardingText('Allow notifications', 'Permitir notificaciones'),
    );
    await tester.tap(
      _onboardingText('Allow notifications', 'Permitir notificaciones'),
    );
    await tester.pumpAndSettle();
    expect(permissions.requests, 1);
    expect(
      _onboardingTextContaining(
        'Permission not granted',
        'No se ha concedido el permiso',
      ),
      findsOneWidget,
    );
    ScaffoldMessenger.of(
      tester.element(_onboardingText('Skip reminder', 'Omitir recordatorio')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pumpAndSettle();
    expect(settings.settings.hasCompletedOnboarding, isTrue);
  });

  testWidgets('disabled notification preference is respected', (tester) async {
    final settings = _SettingsRepository()
      ..settings = const UserSettings(notificationsEnabled: false);
    final permissions = _PermissionService()
      ..value = NotificationPermissionStatus.notDetermined;
    final reminders = _ReminderDataSource();
    final container = _container(
      settings,
      permissions: permissions,
      reminderDataSource: reminders,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await _reachReminder(tester);
    expect(
      _onboardingTextContaining(
        'Notifications are off in Settings',
        'Las notificaciones están desactivadas en Ajustes',
      ),
      findsOneWidget,
    );
    expect(
      _onboardingText('Allow notifications', 'Permitir notificaciones'),
      findsNothing,
    );
    await _openReminderForm(tester);
    await _saveReminder(tester, 'Saved with notifications off');
    expect(reminders.reminders, hasLength(1));
    expect(settings.settings.notificationsEnabled, isFalse);
    expect(permissions.requests, 0);
  });

  testWidgets('first week uses real data and opens tomorrow in Calendar', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime(now.year, now.month, now.day - 2),
      );
    final tasks = _TaskDataSource()
      ..tasks.addAll([
        Task(
          id: 'pending',
          title: 'Due today',
          createdAt: DateTime(now.year, now.month, now.day - 1),
          dueDate: now,
          isCompleted: false,
          priority: Priority.high,
          repeatType: RepeatType.none,
        ),
        Task(
          id: 'done',
          title: 'Completed task',
          createdAt: DateTime(now.year, now.month, now.day - 1),
          isCompleted: true,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        ),
      ]);
    final reminders = _ReminderDataSource()
      ..reminders.add(
        Reminder(
          id: 'reminder',
          title: 'Today reminder',
          createdAt: now,
          scheduledAt: now,
          type: ReminderType.task,
          isActive: true,
        ),
      );
    final container = _container(
      settings,
      taskDataSource: tasks,
      reminderDataSource: reminders,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your first week'), findsOneWidget);
    expect(find.text('Day 3 of 7'), findsOneWidget);
    expect(find.text('Today: 1 task pending'), findsOneWidget);
    for (final key in [
      'first-week-metric-completed',
      'first-week-metric-pending',
      'first-week-metric-reminders',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Due today · high priority'), findsOneWidget);
    expect(find.textContaining('Completed today:'), findsNothing);
    expect(
      find.textContaining('2 days with tasks or reminders created'),
      findsOneWidget,
    );
    expect(
      find.textContaining('activity on other days is unknown'),
      findsOneWidget,
    );
    tasks.tasks[0] = tasks.tasks[0].copyWith(isCompleted: true);
    container.invalidate(tasksProvider);
    await tester.pumpAndSettle();
    expect(find.text('Today: 0 tasks pending'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('first-week-metric-pending')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('first-week-metric-completed')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Plan tomorrow'));
    await tester.tap(find.text('Plan tomorrow'));
    await tester.pumpAndSettle();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final label = tester.widget<Text>(
      find.byKey(const ValueKey('calendar-selected-date-label')),
    );
    final context = tester.element(
      find.byKey(const ValueKey('calendar-selected-date-label')),
    );
    expect(
      label.data,
      MaterialLocalizations.of(context).formatFullDate(tomorrow),
    );
  });

  testWidgets('suggestion dismissal is saved, retryable and survives restart', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime(now.year, now.month, now.day),
        userGoal: UserGoalSelection(goal: UserGoal.manageReminders),
      );
    final container = _container(settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('A reminder can help'), findsOneWidget);
    settings.failWrite = true;
    await tester.ensureVisible(find.text('Dismiss suggestion'));
    await tester.tap(find.text('Dismiss suggestion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save your choice'), findsOneWidget);
    expect(
      settings.settings.hasDismissedFirstWeekSuggestion(
        FirstWeekSuggestion.reminders,
      ),
      isFalse,
    );
    ScaffoldMessenger.of(
      tester.element(find.text('Dismiss suggestion')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    settings.failWrite = false;
    await tester.ensureVisible(find.text('Dismiss suggestion'));
    await tester.tap(find.text('Dismiss suggestion'));
    await tester.pumpAndSettle();
    expect(
      settings.settings.hasDismissedFirstWeekSuggestion(
        FirstWeekSuggestion.reminders,
      ),
      isTrue,
    );
    expect(find.textContaining('A reminder can help'), findsNothing);
    final restarted = _container(settings);
    addTearDown(restarted.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: restarted, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('A reminder can help'), findsNothing);
    expect(find.textContaining('Start by adding a task'), findsOneWidget);
  });

  testWidgets('unavailable reminders are not treated as zero activity', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime(now.year, now.month, now.day),
      );
    final reminders = _ReminderDataSource()..failRead = true;
    final container = _container(settings, reminderDataSource: reminders);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Could not load reminders or recorded activity.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('days with tasks or reminders created'),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('first-week-metric-reminders')),
        matching: find.text('0'),
      ),
      findsNothing,
    );
    reminders.failRead = false;
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('0 days with tasks or reminders created'),
      findsOneWidget,
    );
  });

  testWidgets('opening a suggestion saves it before navigating', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime(now.year, now.month, now.day),
      );
    final container = _container(settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Explore tasks'));
    await tester.tap(find.text('Explore tasks'));
    await tester.pumpAndSettle();
    expect(
      settings.settings.hasDismissedFirstWeekSuggestion(
        FirstWeekSuggestion.tasks,
      ),
      isTrue,
    );
    expect(
      find.byKey(const ValueKey('active-navigation-label-Tasks')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('navigation-destination-Home')));
    await tester.pumpAndSettle();
    expect(find.text('Explore tasks'), findsNothing);
  });

  testWidgets('primary insights action saves an insights suggestion first', (
    tester,
  ) async {
    final now = DateTime(2025, 3, 11, 12);
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        language: 'en',
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime.utc(2025, 3, 8),
      )
      ..writeGate = Completer<void>();
    final container = _container(settings);
    addTearDown(container.dispose);
    var opened = false;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FirstWeekPanel(
                settings: settings.settings,
                tasks: [
                  Task(
                    id: 'done',
                    title: 'Done',
                    createdAt: now,
                    isCompleted: true,
                    priority: Priority.medium,
                    repeatType: RepeatType.none,
                  ),
                ],
                clock: () => now,
                onOpenTasks: () {},
                onOpenCalendar: () {},
                onPlanTomorrow: () {},
                onOpenInsights: () => opened = true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Explore insights'), findsOneWidget);
    await tester.ensureVisible(find.text('Explore insights'));
    await tester.tap(find.text('Explore insights'));
    await tester.pump();
    expect(opened, isFalse);
    expect(settings.writes, 1);
    settings.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(
      settings.settings.hasDismissedFirstWeekSuggestion(
        FirstWeekSuggestion.insights,
      ),
      isTrue,
    );
  });

  testWidgets('Home scrolls its last panel above the safe navigation bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = UserSettings(
        language: 'es',
        hasCompletedOnboarding: true,
        firstWeekStartDate: DateTime.utc(now.year, now.month, now.day),
      );
    final container = _container(settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(bottom: 24),
              viewPadding: const EdgeInsets.only(bottom: 24),
            ),
            child: child!,
          ),
          home: const AppShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final panel = find.byKey(const ValueKey('first-week-panel'));
    final scrollable = find
        .ancestor(of: panel, matching: find.byType(Scrollable))
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('app-navigation-bar-surface'));
    expect(tester.getBottomLeft(panel).dy, lessThan(tester.getTopLeft(bar).dy));
    expect(tester.getBottomLeft(bar).dy, lessThanOrEqualTo(776));
    expect(tester.takeException(), isNull);
  });

  testWidgets('first-week panel localizes Spanish counts and priority', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = UserSettings(
      language: 'es',
      hasCompletedOnboarding: true,
      firstWeekStartDate: DateTime(now.year, now.month, now.day),
    );
    final container = _container(_SettingsRepository()..settings = settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FirstWeekPanel(
                settings: settings,
                tasks: [
                  Task(
                    id: 'one',
                    title: 'User title',
                    createdAt: now,
                    dueDate: now,
                    isCompleted: false,
                    priority: Priority.high,
                    repeatType: RepeatType.none,
                  ),
                ],
                onOpenTasks: () {},
                onOpenCalendar: () {},
                onPlanTomorrow: () {},
                onOpenInsights: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tu primera semana'), findsOneWidget);
    expect(find.text('Día 1 de 7'), findsOneWidget);
    expect(find.text('User title · prioridad alta'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('first-week-metric-reminders')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
    expect(find.text('Planificar mañana'), findsOneWidget);
  });

  testWidgets('first-week panel expires at midnight without restarting', (
    tester,
  ) async {
    var now = DateTime(2025, 3, 14, 23, 59, 59);
    final settings = UserSettings(
      hasCompletedOnboarding: true,
      firstWeekStartDate: DateTime(2025, 3, 8),
    );
    final container = _container(_SettingsRepository()..settings = settings);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: FirstWeekPanel(
              settings: settings,
              tasks: const [],
              clock: () => now,
              onOpenTasks: () {},
              onOpenCalendar: () {},
              onPlanTomorrow: () {},
              onOpenInsights: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your first week'), findsOneWidget);
    expect(find.text('Day 7 of 7'), findsOneWidget);
    now = DateTime(2025, 3, 15);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('first-week-panel')), findsNothing);
  });

  testWidgets('existing and past first-week users keep the usual Home', (
    tester,
  ) async {
    final now = DateTime.now();
    final settings = _SettingsRepository()
      ..settings = const UserSettings(hasCompletedOnboarding: true);
    final first = _container(settings);
    addTearDown(first.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: first, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('first-week-panel')), findsNothing);
    expect(find.text('YOUR PROGRESS TODAY'), findsOneWidget);
    settings.settings = settings.settings.copyWith(
      firstWeekStartDate: DateTime(now.year, now.month, now.day - 7),
    );
    final expired = _container(settings);
    addTearDown(expired.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: expired, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('first-week-panel')), findsNothing);
    expect(find.text('YOUR PROGRESS TODAY'), findsOneWidget);
  });

  testWidgets('first-week panel supports large text and both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final settings = UserSettings(
      hasCompletedOnboarding: true,
      firstWeekStartDate: DateTime(now.year, now.month, now.day),
    );
    final container = _container(_SettingsRepository()..settings = settings);
    addTearDown(container.dispose);
    final semantics = tester.ensureSemantics();
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(brightness: brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: FirstWeekPanel(
                  settings: settings,
                  tasks: const [],
                  onOpenTasks: () {},
                  onOpenCalendar: () {},
                  onPlanTomorrow: () {},
                  onOpenInsights: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your first week'), findsOneWidget);
      expect(find.text('Day 1 of 7'), findsOneWidget);
      expect(find.text('Plan tomorrow'), findsOneWidget);
      await tester.ensureVisible(find.text('Plan tomorrow'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Plan tomorrow')),
        matchesSemantics(
          label: 'Plan tomorrow',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
  });

  testWidgets('first reminder supports large text and both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = _SettingsRepository();
    final container = _container(settings);
    addTearDown(container.dispose);
    final semantics = tester.ensureSemantics();
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(brightness: brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: FirstReminderScreen(onFinish: () async {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        _onboardingText(
          'Create my first reminder',
          'Crear mi primer recordatorio',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(
          _onboardingText(
            'Create my first reminder',
            'Crear mi primer recordatorio',
          ),
        ),
        matchesSemantics(
          label: 'Create my first reminder',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        _onboardingText('Skip reminder', 'Omitir recordatorio'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
  });

  testWidgets('skip preserves personalization and ignores repeated taps', (
    tester,
  ) async {
    final repository = _SettingsRepository()
      ..settings = UserSettings(
        userGoal: UserGoalSelection(goal: UserGoal.manageReminders),
      );
    final tasks = _TaskDataSource();
    final container = _container(repository, taskDataSource: tasks);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip', 'Omitir'));
    await tester.pumpAndSettle();
    await tester.tap(_onboardingText('Skip for now', 'Omitir por ahora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      _onboardingText('Skip reminder', 'Omitir recordatorio'),
    );
    final writesBeforeCompletion = repository.writes;
    repository.writeGate = Completer<void>();
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.tap(_onboardingText('Skip reminder', 'Omitir recordatorio'));
    await tester.pump();
    expect(repository.writes, writesBeforeCompletion + 1);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    repository.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
    expect(tasks.tasks, isEmpty);
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets(
    'first task fits a narrow screen with large text in both themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantics = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(brightness: brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: FirstTaskScreen(onFinish: () async {}),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          _onboardingText('Create my first task', 'Crear mi primera tarea'),
          findsOneWidget,
        );
        expect(
          _onboardingText('Skip for now', 'Omitir por ahora'),
          findsOneWidget,
        );
        await tester.ensureVisible(
          _onboardingText('Create my first task', 'Crear mi primera tarea'),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(
            _onboardingText('Create my first task', 'Crear mi primera tarea'),
          ),
          matchesSemantics(
            label: 'Create my first task',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        expect(tester.takeException(), isNull);
      }
      semantics.dispose();
    },
  );
}
