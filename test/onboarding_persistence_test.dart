import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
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
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/main.dart';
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
    if (failWrite) throw const SettingsStorageException('Write failed');
    settings = value;
  }
}

class _TaskDataSource extends Fake implements TaskDataSource {
  final tasks = <Task>[];
  bool failWrite = false;

  @override
  Future<void> createTask(Task task) async {
    if (failWrite) throw StateError('Task write failed');
    tasks.add(task);
  }

  @override
  Future<List<Task>> getTasks() async => List.of(tasks);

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
  Future<void> createReminder(Reminder reminder) async {
    if (failWrite) throw StateError('Reminder write failed');
    reminders.add(reminder);
  }

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) async {
    if (failRead) throw StateError('Reminder read failed');
    return List.of(reminders);
  }
}

class _Scheduler extends Fake implements ReminderNotificationScheduler {
  bool fail = false;
  int reports = 0;

  @override
  Future<void> synchronize({bool forceReschedule = false}) async {}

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
  _SettingsRepository repository, {
  _TaskDataSource? taskDataSource,
  _ReminderDataSource? reminderDataSource,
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

Future<void> _reachReminder(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip for now'));
  await tester.pumpAndSettle();
}

Future<void> _openReminderForm(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Create my first reminder'));
  await tester.tap(find.text('Create my first reminder'));
  await tester.pumpAndSettle();
}

Future<void> _saveReminder(WidgetTester tester, String title) async {
  await tester.enterText(find.byType(TextFormField).first, title);
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

void main() {
  test('task, reminder and completion persist across SQLite reopen', () async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_first_task_',
    );
    final taskPath = p.join(directory.path, 'tasks.db');
    final settingsPath = p.join(directory.path, 'settings.db');
    final reminderPath = p.join(directory.path, 'reminders.db');
    final taskSource = SQLiteTaskDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: taskPath,
    );
    final settingsSource = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: settingsPath,
    );
    final reminderSource = SQLiteReminderDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: reminderPath,
    );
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
      final reopenedTasks = SQLiteTaskDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: taskPath,
      );
      final reopenedSettings = SQLiteSettingsLocalDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: settingsPath,
      );
      final reopenedReminders = SQLiteReminderDataSource(
        databaseFactory: databaseFactoryFfi,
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
    expect(find.bySemanticsLabel('Loading settings'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);

    repository.load!.complete(repository.settings);
    repository.load = null;
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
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
    expect(find.text('Could not load settings.'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    repository.failRead = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    repository.failWrite = true;
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(
      find.text('Could not save progress. Please try again.'),
      findsOneWidget,
    );
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    repository.failWrite = false;
    await tester.tap(find.text('Skip reminder'));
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
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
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
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.text('Manage my reminders'));
    await tester.tap(find.text('Manage my reminders'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rose'));
    await tester.tap(find.text('Rose'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
    expect(repository.settings.themePreference, ThemePreference.dark);
    expect(repository.settings.accentColor, AccentColorPreference.rose);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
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
    final repository = _SettingsRepository()..failWrite = true;
    final container = _container(repository);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 2; index++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Manage my reminders'));
    await tester.tap(find.text('Manage my reminders'));
    await tester.pump();
    expect(find.text('Could not save your goal.'), findsOneWidget);
    expect(repository.settings.userGoal, isNull);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    repository.failWrite = false;
    await tester.tap(find.text('Manage my reminders'));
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
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Organize your life'), findsOneWidget);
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
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Manage my reminders'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.text('Manage my reminders')).height,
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
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create my first task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'My first task');
    await tester.ensureVisible(find.text('Create Task'));
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();
    expect(tasks.tasks.single.title, 'My first task');
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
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
    expect(repository.writes, 1);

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
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create my first task'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FirstTaskScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    await tester.tap(find.text('Create my first task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Retry task');
    await tester.ensureVisible(find.text('Create Task'));
    await tester.tap(find.text('Create Task'));
    await tester.pump();
    expect(find.text('Could not save task'), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
    expect(tasks.tasks, isEmpty);
    ScaffoldMessenger.of(
      tester.element(find.text('Create Task')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    tasks.failWrite = false;
    await tester.ensureVisible(find.text('Create Task'));
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();
    expect(tasks.tasks.single.title, 'Retry task');
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(repository.settings.hasCompletedOnboarding, isFalse);
  });

  testWidgets(
    'a failed completion can retry without creating another reminder',
    (tester) async {
      final repository = _SettingsRepository()..failWrite = true;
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
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create my first task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Saved task');
      await tester.ensureVisible(find.text('Create Task'));
      await tester.tap(find.text('Create Task'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create my first reminder'));
      await tester.tap(find.text('Create my first reminder'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Saved reminder',
      );
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(find.text('Your reminder is ready'), findsOneWidget);
      expect(find.text('Create my first reminder'), findsNothing);
      expect(repository.settings.hasCompletedOnboarding, isFalse);
      expect(tasks.tasks, hasLength(1));
      expect(reminders.reminders, hasLength(1));
      repository.failWrite = false;
      await tester.tap(find.text('Finish setup'));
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
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create my first task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'My task');
      await tester.ensureVisible(find.text('Create Task'));
      await tester.tap(find.text('Create Task'));
      await tester.pumpAndSettle();
      expect(settings.settings.hasCompletedOnboarding, isFalse);
      await tester.ensureVisible(find.text('No linked task'));
      await tester.tap(find.text('No linked task'));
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
      find.text('No task needed: create a standalone reminder.'),
      findsOneWidget,
    );
    await _openReminderForm(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FirstReminderScreen), findsOneWidget);
    expect(settings.settings.hasCompletedOnboarding, isFalse);
    await _openReminderForm(tester);
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);
    await _saveReminder(tester, 'Standalone reminder');
    expect(find.text('Could not save reminder'), findsOneWidget);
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
      find.textContaining('some notifications could not be scheduled'),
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
            find.text('Device notifications are allowed.'),
            findsOneWidget,
          );
          expect(find.text('Allow notifications'), findsNothing);
        } else if (status == NotificationPermissionStatus.permanentlyDenied) {
          expect(
            find.textContaining('Device notifications are blocked.'),
            findsOneWidget,
          );
          expect(find.text('Allow notifications'), findsNothing);
        } else {
          expect(find.text('Allow notifications'), findsOneWidget);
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
    await tester.ensureVisible(find.text('Allow notifications'));
    await tester.tap(find.text('Allow notifications'));
    await tester.pumpAndSettle();
    expect(permissions.requests, 1);
    expect(find.textContaining('Permission not granted'), findsOneWidget);
    ScaffoldMessenger.of(
      tester.element(find.text('Skip reminder')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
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
      find.textContaining('Notifications are off in Settings'),
      findsOneWidget,
    );
    expect(find.text('Allow notifications'), findsNothing);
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
    expect(find.text('Your first week · Day 3 of 7'), findsOneWidget);
    expect(
      find.text('Current tasks: 1 pending due today · 1 pending · 1 completed'),
      findsOneWidget,
    );
    expect(find.text('Due today · high priority'), findsOneWidget);
    expect(find.textContaining('Completed today:'), findsNothing);
    expect(
      find.text("1 active reminder saved with today's date"),
      findsOneWidget,
    );
    expect(
      find.textContaining('2 days with recorded task or reminder creation'),
      findsOneWidget,
    );
    expect(find.textContaining('Other days are unknown.'), findsOneWidget);
    tasks.tasks[0] = tasks.tasks[0].copyWith(isCompleted: true);
    container.invalidate(tasksProvider);
    await tester.pumpAndSettle();
    expect(
      find.text('Current tasks: 0 pending due today · 0 pending · 2 completed'),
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
      find.textContaining('days with recorded task or reminder creation'),
      findsNothing,
    );
    reminders.failRead = false;
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('0 days with recorded task or reminder creation'),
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
    expect(find.text('Your first week · Day 7 of 7'), findsOneWidget);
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
    expect(find.text("Today's Focus"), findsOneWidget);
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
    expect(find.text("Today's Focus"), findsOneWidget);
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
      expect(find.text('Your first week · Day 1 of 7'), findsOneWidget);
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
      await tester.ensureVisible(find.text('Create my first reminder'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Create my first reminder')),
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
      expect(find.text('Skip reminder'), findsOneWidget);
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
      )
      ..writeGate = Completer<void>();
    final tasks = _TaskDataSource();
    final container = _container(repository, taskDataSource: tasks);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
    await tester.tap(find.text('Skip reminder'));
    await tester.pump();
    expect(repository.writes, 1);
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
        expect(find.text('Create my first task'), findsOneWidget);
        expect(find.text('Skip for now'), findsOneWidget);
        await tester.ensureVisible(find.text('Create my first task'));
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.text('Create my first task')),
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
