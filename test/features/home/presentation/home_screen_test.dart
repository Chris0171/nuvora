import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/home/presentation/screens/home_screen.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/onboarding/presentation/widgets/first_week_panel.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:path/path.dart' as p;

class _Tasks extends Fake implements TaskRepository {
  _Tasks(this.items);
  List<Task> items;
  int? lastGeneration;
  Object? failure;
  Completer<void>? wait;

  @override
  Future<List<Task>> getTasks() async => List.of(items);

  @override
  Future<void> updateTaskCompletion({
    required String taskId,
    required bool isCompleted,
    int dataGeneration = 0,
  }) async {
    lastGeneration = dataGeneration;
    await wait?.future;
    if (failure case final error?) throw error;
    items = [
      for (final task in items)
        if (task.id == taskId)
          task.copyWith(isCompleted: isCompleted)
        else
          task,
    ];
  }
}

Task _task(
  String id, {
  DateTime? due,
  bool completed = false,
  bool archived = false,
  int generation = 0,
  Priority priority = Priority.medium,
  String? categoryId,
}) => Task(
  id: id,
  title: id,
  createdAt: DateTime(2025),
  dueDate: due,
  isCompleted: completed,
  priority: priority,
  categoryId: categoryId,
  repeatType: RepeatType.none,
  archived: archived,
  dataGeneration: generation,
);

Reminder _reminder(String id, DateTime date, {bool active = true}) => Reminder(
  id: id,
  title: id,
  scheduledAt: date,
  type: ReminderType.task,
  isActive: active,
  createdAt: DateTime(2025),
);

Widget _app({
  required _Tasks tasks,
  Future<List<Task>> Function()? loadTasks,
  Future<List<Reminder>> Function()? loadReminders,
  Future<List<Category>> Function()? loadCategories,
  ThemeData? theme,
  bool disableAnimations = false,
  double textScale = 1,
  double shellInset = 0,
  Locale locale = const Locale('en'),
  ValueNotifier<bool>? visible,
}) => ProviderScope(
  overrides: [
    taskControllerProvider.overrideWithValue(TaskController(repository: tasks)),
    if (loadTasks != null) tasksProvider.overrideWith((ref) => loadTasks()),
    remindersProvider.overrideWith(
      (ref) => loadReminders?.call() ?? Future.value([]),
    ),
    categoriesProvider.overrideWith(
      (ref) => loadCategories?.call() ?? Future.value([]),
    ),
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme ?? AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: Padding(
      padding: EdgeInsets.symmetric(horizontal: shellInset),
      child: visible == null
          ? const HomeScreen()
          : ValueListenableBuilder(
              valueListenable: visible,
              builder: (_, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: const HomeScreen(),
            ),
    ),
  ),
);

double _ringValue(WidgetTester tester) => tester
    .widget<CircularProgressIndicator>(
      find.byKey(const ValueKey('home-daily-progress')),
    )
    .value!;

Future<void> _frames(WidgetTester tester, int milliseconds) async {
  for (var elapsed = 0; elapsed < milliseconds; elapsed += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _pumpUntilRing(WidgetTester tester) async {
  final ring = find.byKey(const ValueKey('home-daily-progress'));
  for (var i = 0; i < 10 && ring.evaluate().isEmpty; i++) {
    await tester.pump();
  }
}

void _expectRing(WidgetTester tester, double value) {
  expect(_ringValue(tester), value);
  expect(
    tester
        .widget<Text>(find.byKey(const ValueKey('home-progress-percent')))
        .data,
    NumberFormat.decimalPercentPattern(
      locale: 'en',
      decimalDigits: 0,
    ).format(value),
  );
}

_Tasks _fiveTasks(int completed) => _Tasks([
  for (var i = 0; i < 5; i++)
    _task('Task $i', due: DateTime.now(), completed: i < completed),
]);

Future<void> _reload(WidgetTester tester) async {
  ProviderScope.containerOf(
    tester.element(find.byType(HomeScreen)),
  ).invalidate(tasksProvider);
  await tester.pump();
  await tester.pump();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

double _contrast(Color foreground, Color background) {
  final luminances = [
    foreground.computeLuminance(),
    background.computeLuminance(),
  ]..sort();
  return (luminances.last + 0.05) / (luminances.first + 0.05);
}

void main() {
  setUpAll(() async {
    var directory = File(Platform.resolvedExecutable).parent;
    while (true) {
      final font = File(
        p.join(
          directory.path,
          'bin',
          'cache',
          'artifacts',
          'material_fonts',
          'roboto-regular.ttf',
        ),
      );
      if (await font.exists()) {
        final loader = FontLoader('Roboto')
          ..addFont(
            font.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
          );
        await loader.load();
        return;
      }
      if (directory.parent.path == directory.path) {
        throw StateError('Flutter SDK Roboto font not found');
      }
      directory = directory.parent;
    }
  });

  test('localized progress uses plurals and regional number formats', () {
    final es = lookupAppLocalizations(const Locale('es'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(es.homeTodayCompleted(1, 1), '1 de 1 tarea de hoy completada');
    expect(es.homeTodayCompleted(2, 1), '1 de 2 tareas de hoy completadas');
    expect(en.homeTodayCompleted(1, 1), '1 of 1 task due today completed');
    expect(en.homeTodayCompleted(2, 1), '1 of 2 tasks due today completed');
    expect(es.homeTodayPending(0), '0 tareas pendientes de hoy');
    expect(es.homeTodayPending(1), '1 tarea pendiente de hoy');
    expect(es.homeTodayPending(2), '2 tareas pendientes de hoy');
    expect(en.homeTodayPending(0), '0 tasks due today remaining');
    expect(en.homeTodayPending(1), '1 task due today remaining');
    expect(en.homeTodayPending(2), '2 tasks due today remaining');
    expect(es.firstWeekDueTasks(0), 'Hoy: 0 tareas pendientes');
    expect(es.firstWeekDueTasks(1), 'Hoy: 1 tarea pendiente');
    expect(es.firstWeekDueTasks(2), 'Hoy: 2 tareas pendientes');
    expect(en.firstWeekDueTasks(0), 'Today: 0 tasks pending');
    expect(en.firstWeekDueTasks(1), 'Today: 1 task pending');
    expect(en.firstWeekDueTasks(2), 'Today: 2 tasks pending');
    expect(es.firstWeekPendingMetric(0), 'Tareas pendientes');
    expect(es.firstWeekPendingMetric(1), 'Tarea pendiente');
    expect(es.firstWeekPendingMetric(2), 'Tareas pendientes');
    expect(es.homeSeeAllTasks(10000), 'Ver todas las tareas (10.000)');
    expect(en.homeSeeAllTasks(10000), 'See all tasks (10,000)');
  });

  testWidgets('Spanish Home localizes progress and preserves user content', (
    tester,
  ) async {
    final tasks = _Tasks([
      _task('Mi tarea / My task', due: DateTime.now(), completed: true),
    ]);
    await tester.pumpWidget(_app(tasks: tasks, locale: const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('TU PROGRESO DE HOY'), findsOneWidget);
    expect(find.text('1 de 1 tarea completada'), findsOneWidget);
    expect(find.text('0 tareas pendientes'), findsOneWidget);
    expect(find.text('Mi tarea / My task'), findsOneWidget);
    expect(find.text('Crear recordatorio'), findsOneWidget);
    expect(find.text('No hay próximos recordatorios'), findsOneWidget);
  });

  testWidgets('Spanish Home localizes retryable errors', (tester) async {
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([]),
        locale: const Locale('es'),
        loadTasks: () async => throw StateError('unavailable'),
        loadReminders: () async => throw StateError('unavailable'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se pudieron cargar las tareas.'), findsNWidgets(2));
    expect(
      find.text('No se pudieron cargar los recordatorios.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsWidgets);
    expect(find.text('Reintentar recordatorios'), findsOneWidget);
  });

  testWidgets('loading and retryable errors are distinct from empty data', (
    tester,
  ) async {
    final pending = Completer<List<Task>>();
    var failed = false;
    final tasks = _Tasks([]);
    await tester.pumpWidget(
      _app(
        tasks: tasks,
        loadTasks: () =>
            failed ? Future.error(StateError('unavailable')) : pending.future,
        loadReminders: () async => throw StateError('unavailable'),
      ),
    );
    await tester.pump();
    expect(find.text('Loading your dashboard...'), findsOneWidget);
    expect(find.text('Could not load reminders.'), findsOneWidget);
    expect(find.text('Nothing on your list'), findsNothing);
    failed = true;
    pending.completeError(StateError('unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load tasks.'), findsNWidgets(2));
    expect(find.text('Retry'), findsWidgets);
    expect(find.text('Nothing on your list'), findsNothing);
  });

  testWidgets('empty dashboard uses honest empty states', (tester) async {
    await tester.pumpWidget(_app(tasks: _Tasks([])));
    await tester.pumpAndSettle();
    expect(find.text('No tasks due today.'), findsOneWidget);
    expect(find.text('Nothing on your list'), findsOneWidget);
    expect(find.text('No upcoming reminders'), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byKey(const ValueKey('home-daily-progress')),
          )
          .value,
      0,
    );
    expect(find.text('0 tasks remaining'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home-progress-complete-ring')),
      findsNothing,
    );
  });

  testWidgets('zero progress keeps today counts and accessible indicator', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(tasks: _Tasks([_task('Pending', due: DateTime.now())])),
    );
    await tester.pumpAndSettle();
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0 of 1 task completed'), findsOneWidget);
    expect(find.text('1 task remaining'), findsOneWidget);
    expect(
      find.bySemanticsLabel('0 of 1 task due today completed'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('1 task due today remaining'), findsOneWidget);
    expect(find.bySemanticsLabel('Tasks due today completed'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'shows real daily progress, relevant tasks and upcoming reminders',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12);
      final tasks = _Tasks([
        _task('Completed today', due: today, completed: true),
        _task('Pending today', due: today, generation: 7),
        _task('Overdue', due: today.subtract(const Duration(days: 1))),
        _task('Unscheduled'),
        _task('Future task', due: today.add(const Duration(days: 2))),
        _task('Archived', due: today, archived: true),
      ]);
      await tester.pumpWidget(
        _app(
          tasks: tasks,
          loadReminders: () async => [
            _reminder('Next reminder', now.add(const Duration(hours: 1))),
            _reminder('Past reminder', now.subtract(const Duration(hours: 1))),
            _reminder(
              'Inactive reminder',
              now.add(const Duration(hours: 2)),
              active: false,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1 of 2 tasks completed'), findsOneWidget);
      expect(find.text('1 task remaining'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-progress-complete-ring')),
        findsNothing,
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byKey(const ValueKey('home-daily-progress')),
            )
            .value,
        0.5,
      );
      expect(find.text('Pending today'), findsOneWidget);
      expect(find.text('Overdue'), findsWidgets);
      expect(find.text('Unscheduled'), findsOneWidget);
      expect(find.text('Future task'), findsNothing);
      expect(find.text('Archived'), findsNothing);
      expect(find.text('Next reminder'), findsOneWidget);
      expect(find.text('Past reminder'), findsNothing);
      expect(find.text('Inactive reminder'), findsNothing);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('home-task-toggle-Pending today')),
      );
      expect(tasks.lastGeneration, 7);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('2 of 2 tasks completed'), findsOneWidget);
      expect(find.text('0 tasks remaining'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-progress-complete-ring')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home-progress-percent')),
        findsOneWidget,
      );
    },
  );

  testWidgets('priority and status remain visible in both languages', (
    tester,
  ) async {
    final tasks = _Tasks([
      _task('Important', due: DateTime.now(), priority: Priority.urgent),
      _task('Finished', due: DateTime.now(), completed: true),
    ]);
    await tester.pumpWidget(_app(tasks: tasks, locale: const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Priority: urgent'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    await tester.pumpWidget(_app(tasks: tasks, locale: const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('Prioridad: urgente'), findsOneWidget);
    expect(find.text('Completada'), findsOneWidget);
    expect(find.text('Important'), findsOneWidget);
  });

  testWidgets('stale task writes reload and show feedback', (tester) async {
    final tasks = _Tasks([
      _task('Old task', due: DateTime.now(), generation: 3),
    ])..failure = const StaleDataException(3, 4);
    await tester.pumpWidget(_app(tasks: tasks));
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Old task')),
    );
    expect(
      find.text('Your data changed. Tasks have been refreshed.'),
      findsOneWidget,
    );
    expect(tasks.items.single.isCompleted, isFalse);
  });

  testWidgets('completion cannot be submitted twice while saving', (
    tester,
  ) async {
    final tasks = _Tasks([_task('Saving task', due: DateTime.now())])
      ..wait = Completer<void>();
    await tester.pumpWidget(_app(tasks: tasks));
    await tester.pumpAndSettle();
    final checkbox = find.byKey(const ValueKey('home-task-toggle-Saving task'));
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await tester.pump();
    expect(tester.widget<Checkbox>(checkbox).onChanged, isNull);
    tasks.wait!.complete();
    await tester.pumpAndSettle();
    expect(tasks.items.single.isCompleted, isTrue);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('haptics occur once only after successful user actions', (
    tester,
  ) async {
    final calls = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final tasks = _Tasks([
      _task('First', due: DateTime.now()),
      _task('Last', due: DateTime.now()),
      _task('Unscheduled'),
    ]);
    await tester.pumpWidget(_app(tasks: tasks));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-First')),
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Last')),
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Last')),
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Unscheduled')),
    );
    expect(calls, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.lightImpact',
    ]);
  });

  testWidgets(
    'concurrent completions provide one haptic per confirmed action',
    (tester) async {
      final calls = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final tasks = _Tasks([
        _task('First', due: DateTime.now()),
        _task('Last', due: DateTime.now()),
      ])..wait = Completer<void>();
      await tester.pumpWidget(_app(tasks: tasks));
      await tester.pumpAndSettle();
      final first = find.byKey(const ValueKey('home-task-toggle-First'));
      final last = find.byKey(const ValueKey('home-task-toggle-Last'));
      await tester.ensureVisible(first);
      await tester.pumpAndSettle();
      final duplicate = tester.widget<Checkbox>(first).onChanged!;
      await tester.tap(first);
      await tester.pump();
      duplicate(true);
      await tester.tap(last);
      await tester.pump();
      expect(calls, isEmpty);
      tasks.wait!.complete();
      await tester.pumpAndSettle();
      expect(calls, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
    },
  );

  testWidgets('failed task updates do not vibrate', (tester) async {
    final calls = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([_task('Fail', due: DateTime.now())])
          ..failure = StateError('unavailable'),
      ),
    );
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Fail')),
    );
    expect(calls, isEmpty);
    expect(
      find.text('Could not update task. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('reminder failure can be retried independently', (tester) async {
    var failed = true;
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([]),
        loadReminders: () async {
          if (failed) throw StateError('unavailable');
          return [
            _reminder(
              'Recovered reminder',
              DateTime.now().add(const Duration(days: 1)),
            ),
          ];
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load reminders.'), findsOneWidget);
    failed = false;
    await _tapVisible(tester, find.text('Retry reminders'));
    expect(find.text('Recovered reminder'), findsOneWidget);
  });

  testWidgets('task and reminder open their existing detail screens', (
    tester,
  ) async {
    final reminder = _reminder(
      'Appointment',
      DateTime.now().add(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([_task('Open task', due: DateTime.now())]),
        loadReminders: () async => [reminder],
      ),
    );
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-open-Open task')),
    );
    expect(
      tester.widget<TaskDetailScreen>(find.byType(TaskDetailScreen)).task.id,
      'Open task',
    );
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-reminder-Appointment')),
    );
    expect(
      tester
          .widget<CreateReminderScreen>(find.byType(CreateReminderScreen))
          .initialReminder
          ?.id,
      'Appointment',
    );
  });

  testWidgets('quick actions navigate to existing create screens', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _Tasks([])));
    await tester.pumpAndSettle();
    for (final (label, screen) in [
      ('Create Task', CreateTaskScreen),
      ('Create Note', CreateNoteScreen),
      ('Create Reminder', CreateReminderScreen),
    ]) {
      await _tapVisible(tester, find.text(label));
      expect(find.byType(screen), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('quick actions respond to hover and press without resizing', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _Tasks([])));
    await tester.pumpAndSettle();
    final label = find.text('Create Task');
    final scaleFinder = find
        .ancestor(of: label, matching: find.byType(AnimatedScale))
        .first;
    final materialFinder = find
        .descendant(of: scaleFinder, matching: find.byType(Material))
        .first;
    final originalSize = tester.getSize(scaleFinder);
    final originalColor = tester.widget<Material>(materialFinder).color;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(label));
    await tester.pumpAndSettle();
    expect(tester.widget<Material>(materialFinder).elevation, AppElevation.xs);
    expect(tester.widget<Material>(materialFinder).color, isNot(originalColor));
    final touch = await tester.startGesture(tester.getCenter(label));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 0.97);
    expect(tester.getSize(scaleFinder), originalSize);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);
    await mouse.removePointer();
    await tester.pumpAndSettle();
    expect(
      tester.widget<Material>(materialFinder).elevation,
      AppElevation.none,
    );
  });

  testWidgets('quick actions use short hover and press transitions', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _Tasks([])));
    await tester.pumpAndSettle();
    final scale = find
        .ancestor(
          of: find.text('Create Task'),
          matching: find.byType(AnimatedScale),
        )
        .first;
    final material = find
        .descendant(of: scale, matching: find.byType(Material))
        .first;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(scale));
    await tester.pump();
    expect(
      tester.widget<Material>(material).animationDuration,
      const Duration(milliseconds: 110),
    );
    await mouse.removePointer();
    await tester.pumpAndSettle();

    final touch = await tester.startGesture(tester.getCenter(scale));
    await tester.pump();
    expect(
      tester.widget<AnimatedScale>(scale).duration,
      const Duration(milliseconds: 60),
    );
    await tester.pump(const Duration(milliseconds: 70));
    await touch.cancel();
    await tester.pump();
    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    expect(
      tester.widget<AnimatedScale>(scale).duration,
      const Duration(milliseconds: 110),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('a short tap shows the press and navigates without waiting', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _Tasks([])));
    await tester.pumpAndSettle();
    for (final (label, screen) in [
      ('Create Task', CreateTaskScreen),
      ('Create Note', CreateNoteScreen),
      ('Create Reminder', CreateReminderScreen),
    ]) {
      final scale = find
          .ancestor(
            of: find.text(label, skipOffstage: false),
            matching: find.byType(AnimatedScale, skipOffstage: false),
          )
          .first;
      await tester.ensureVisible(scale);
      await tester.pumpAndSettle();
      final touch = await tester.startGesture(tester.getCenter(scale));
      await touch.up();
      await tester.pump();
      expect(find.byType(screen, skipOffstage: false), findsOneWidget);
      expect(tester.widget<AnimatedScale>(scale).scale, 0.97);
      await tester.pump(const Duration(milliseconds: 70));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(scale).scale, 1);
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('quick action feedback respects reduced motion', (tester) async {
    await tester.pumpWidget(_app(tasks: _Tasks([]), disableAnimations: true));
    await tester.pumpAndSettle();
    final scale = find
        .ancestor(
          of: find.text('Create Task'),
          matching: find.byType(AnimatedScale),
        )
        .first;
    final touch = await tester.startGesture(tester.getCenter(scale));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(scale).scale, 0.97);
    expect(tester.widget<AnimatedScale>(scale).duration, Duration.zero);
    await touch.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets('large Spanish text fits on a small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([
          _task(
            'Tarea importante',
            due: DateTime.now(),
            priority: Priority.high,
          ),
        ]),
        locale: const Locale('es'),
        textScale: 2,
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Crear recordatorio'));
    expect(find.byType(CreateReminderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('task rows show real categories and keep independent controls', (
    tester,
  ) async {
    final tasks = _Tasks([
      _task(
        'Categorized',
        due: DateTime.now().subtract(const Duration(days: 1)),
        categoryId: 'work',
        priority: Priority.high,
      ),
    ]);
    await tester.pumpWidget(
      _app(
        tasks: tasks,
        loadCategories: () async => [
          const Category(id: 'work', name: 'Trabajo'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Trabajo'), findsOneWidget);
    expect(find.text('Priority: high'), findsOneWidget);
    expect(find.textContaining('Overdue ·'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(
      find.byKey(const ValueKey('home-task-toggle-Categorized')),
    );
    expect(checkbox.shape, isA<CircleBorder>());
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('home-task-toggle-Categorized')),
    );
    expect(tasks.items.single.isCompleted, isTrue);
    expect(find.byType(TaskDetailScreen), findsNothing);
  });

  testWidgets('category loading errors can be retried without hiding tasks', (
    tester,
  ) async {
    var failed = true;
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([_task('Visible task', categoryId: 'work')]),
        loadCategories: () async {
          if (failed) throw StateError('unavailable');
          return [const Category(id: 'work', name: 'Work')];
        },
      ),
    );
    await tester.pumpAndSettle();
    final strings = lookupAppLocalizations(const Locale('en'));
    expect(find.text('Visible task'), findsOneWidget);
    expect(find.text(strings.taskCategoriesError), findsOneWidget);
    failed = false;
    await _tapVisible(tester, find.text(strings.retry));
    expect(find.text('Work'), findsOneWidget);
    expect(find.text(strings.taskCategoriesError), findsNothing);
  });

  testWidgets('limits tasks and shows reminders in chronological order', (
    tester,
  ) async {
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([
          for (var i = 0; i < 5; i++)
            _task('Task $i', due: now.subtract(Duration(days: 5 - i))),
        ]),
        loadReminders: () async => [
          for (var i = 4; i >= 1; i--)
            _reminder('Reminder $i', now.add(Duration(days: i))),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Task 0'), findsOneWidget);
    expect(find.text('Task 3'), findsOneWidget);
    expect(find.text('Task 4'), findsNothing);
    expect(find.text('1 more on your list'), findsOneWidget);
    expect(find.text('Reminder 1'), findsOneWidget);
    expect(find.text('Reminder 3'), findsOneWidget);
    expect(find.text('Reminder 4'), findsNothing);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Reminder 1')).dy,
      lessThan(tester.getTopLeft(find.text('Reminder 2')).dy),
    );
  });

  for (final dark in [false, true]) {
    testWidgets('progress card contrast in dark=$dark', (tester) async {
      await tester.pumpWidget(
        _app(
          tasks: _Tasks([_task('Today', due: DateTime.now())]),
          theme: dark
              ? AppTheme.dark(seedColor: const Color(0xFF8B5CF6))
              : AppTheme.light(seedColor: const Color(0xFF8B5CF6)),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('home-progress-card'));
      final box = tester.widget<Container>(
        find.descendant(of: card, matching: find.byType(Container)).first,
      );
      final background = (box.decoration! as BoxDecoration).color!;
      final foreground = tester
          .widget<Text>(find.text('YOUR PROGRESS TODAY'))
          .style!
          .color!;
      expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5));
    });

    testWidgets('completed progress has a visible ring in dark=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          tasks: _Tasks([
            _task('Completed', due: DateTime.now(), completed: true),
          ]),
          theme: dark
              ? AppTheme.dark(seedColor: const Color(0xFF8B5CF6))
              : AppTheme.light(seedColor: const Color(0xFF8B5CF6)),
        ),
      );
      await _pumpUntilRing(tester);
      await _frames(tester, 300);
      final indicator = find.byKey(const ValueKey('home-daily-progress'));
      final animatedValue = tester
          .widget<CircularProgressIndicator>(indicator)
          .value!;
      expect(animatedValue, greaterThan(0));
      expect(animatedValue, lessThan(1));
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('home-progress-percent')))
            .data,
        NumberFormat.decimalPercentPattern(
          locale: 'en',
          decimalDigits: 0,
        ).format(animatedValue),
      );
      expect(
        find.byKey(const ValueKey('home-progress-complete-ring')),
        findsNothing,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 30));
      expect(
        tester.widget<CircularProgressIndicator>(indicator).value,
        greaterThan(animatedValue),
      );
      await _frames(tester, 300);
      final scale = find
          .ancestor(of: indicator, matching: find.byType(Transform))
          .first;
      expect(
        tester.widget<Transform>(scale).transform.entry(0, 0),
        greaterThan(1),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<CircularProgressIndicator>(indicator).value, 1);
      expect(tester.getSize(indicator), const Size(96, 96));
      final ring = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('home-progress-complete-ring')),
      );
      final ringBorder = (ring.decoration as BoxDecoration).border! as Border;
      final card = find.byKey(const ValueKey('home-progress-card'));
      final surface = tester.widget<Container>(
        find.descendant(of: card, matching: find.byType(Container)).first,
      );
      final background = (surface.decoration! as BoxDecoration).color!;
      expect(
        _contrast(ringBorder.top.color, background),
        greaterThanOrEqualTo(4.5),
      );
      expect(find.text('100%'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<CircularProgressIndicator>(indicator).value, 1);
      expect(tester.widget<Transform>(scale).transform.entry(0, 0), 1);
    });
  }

  testWidgets('progress and number interpolate together after a task update', (
    tester,
  ) async {
    final tasks = _Tasks([
      _task('Done', due: DateTime.now(), completed: true),
      _task('Pending', due: DateTime.now()),
    ]);
    await tester.pumpWidget(_app(tasks: tasks));
    await tester.pumpAndSettle();
    final indicator = find.byKey(const ValueKey('home-daily-progress'));
    expect(tester.widget<CircularProgressIndicator>(indicator).value, 0.5);
    final checkbox = find.byKey(const ValueKey('home-task-toggle-Pending'));
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await _frames(tester, 300);
    final value = tester.widget<CircularProgressIndicator>(indicator).value!;
    expect(value, greaterThan(0.5));
    expect(value, lessThan(1));
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('home-progress-percent')))
          .data,
      NumberFormat.decimalPercentPattern(
        locale: 'en',
        decimalDigits: 0,
      ).format(value),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CircularProgressIndicator>(indicator).value, 1);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('reduced motion shows completed progress without animation', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        tasks: _Tasks([_task('Done', due: DateTime.now(), completed: true)]),
        disableAnimations: true,
      ),
    );
    await _pumpUntilRing(tester);
    _expectRing(tester, 1);
  });

  testWidgets('progress ring fills frame by frame from zero', (tester) async {
    await tester.pumpWidget(_app(tasks: _fiveTasks(3)));
    await _pumpUntilRing(tester);
    final samples = <double>[_ringValue(tester)];
    for (var i = 0; i < 4; i++) {
      await _frames(tester, 160);
      samples.add(_ringValue(tester));
      _expectRing(tester, samples.last);
    }
    expect(samples.first, 0);
    for (var i = 1; i < samples.length; i++) {
      expect(samples[i], greaterThan(samples[i - 1]));
    }
    expect(samples.last, lessThan(0.6));
    // Halfway through the 800 ms the ease-in-out curve is halfway filled.
    expect(samples[2], inInclusiveRange(0.15, 0.4));
    await tester.pumpAndSettle();
    _expectRing(tester, 0.6);
  });

  testWidgets('a stalled frame does not skip the progress fill', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _fiveTasks(3)));
    await _pumpUntilRing(tester);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 600));
    expect(_ringValue(tester), inExclusiveRange(0, 0.02));
    await tester.pumpAndSettle();
    _expectRing(tester, 0.6);
  });

  testWidgets(
    'progress continues from the previous value and ignores rebuilds',
    (tester) async {
      final tasks = _fiveTasks(2);
      await tester.pumpWidget(_app(tasks: tasks));
      await tester.pumpAndSettle();

      await _reload(tester);
      _expectRing(tester, 0.4);
      expect(tester.hasRunningAnimations, isFalse);

      tasks.items = _fiveTasks(4).items;
      await _reload(tester);
      expect(_ringValue(tester), closeTo(0.4, 0.001));
      await _frames(tester, 400);
      final middle = _ringValue(tester);
      expect(middle, inExclusiveRange(0.4, 0.8));

      await _reload(tester);
      expect(_ringValue(tester), greaterThanOrEqualTo(middle));
      await _frames(tester, 480);
      _expectRing(tester, 0.8);

      tasks.items = _fiveTasks(1).items;
      await _reload(tester);
      expect(_ringValue(tester), closeTo(0.8, 0.001));
      await _frames(tester, 400);
      expect(_ringValue(tester), inExclusiveRange(0.2, 0.8));
      await tester.pumpAndSettle();
      _expectRing(tester, 0.2);
    },
  );

  testWidgets('returning from a pushed screen fills the ring again from zero', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _fiveTasks(3)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Reminder'));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    expect(_ringValue(tester), 0);
    await _frames(tester, 400);
    expect(_ringValue(tester), inExclusiveRange(0, 0.6));
    await tester.pumpAndSettle();
    _expectRing(tester, 0.6);
  });

  testWidgets('a change made while Home is hidden fills from zero on return', (
    tester,
  ) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final tasks = _fiveTasks(1);
    await tester.pumpWidget(_app(tasks: tasks, visible: visible));
    await tester.pumpAndSettle();

    visible.value = false;
    await tester.pump();
    tasks.items = _fiveTasks(5).items;
    await _reload(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(_ringValue(tester), 0);

    visible.value = true;
    await tester.pump();
    expect(_ringValue(tester), 0);
    await _frames(tester, 400);
    expect(_ringValue(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    _expectRing(tester, 1);
  });

  testWidgets(
    'reminder bell swings only while visible and is disposed safely',
    (tester) async {
      await tester.pumpWidget(_app(tasks: _Tasks([])));
      await tester.pumpAndSettle();
      final bell = find.byKey(const ValueKey('home-reminder-bell'));
      await tester.ensureVisible(bell);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<Transform>(bell).transform.entry(1, 0), isNot(0));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<Transform>(bell).transform.entry(1, 0),
        closeTo(0, 0.001),
      );

      await tester.ensureVisible(find.text('YOUR PROGRESS TODAY'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      expect(tester.widget<Transform>(bell).transform.entry(1, 0), 0);

      await tester.ensureVisible(bell);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(tester.widget<Transform>(bell).transform.entry(1, 0), 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<Transform>(bell).transform.entry(1, 0), isNot(0));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reminder bell remains still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(_app(tasks: _Tasks([]), disableAnimations: true));
    await tester.pumpAndSettle();
    final bell = find.byKey(const ValueKey('home-reminder-bell'));
    await tester.ensureVisible(bell);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<Transform>(bell).transform.entry(1, 0), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reminder bell stops when its tab disables tickers', (
    tester,
  ) async {
    final enabled = ValueNotifier(true);
    addTearDown(enabled.dispose);
    final home = _app(tasks: _Tasks([]));
    await tester.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: enabled,
        child: home,
        builder: (context, value, child) =>
            TickerMode(enabled: value, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    final bell = find.byKey(const ValueKey('home-reminder-bell'));
    await tester.ensureVisible(bell);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<Transform>(bell).transform.entry(1, 0), isNot(0));
    enabled.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<Transform>(bell).transform.entry(1, 0), 0);
    enabled.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<Transform>(bell).transform.entry(1, 0), isNot(0));
  });

  for (final dark in [false, true]) {
    testWidgets('priority badges remain legible in dark=$dark', (tester) async {
      final theme = dark
          ? AppTheme.dark(seedColor: const Color(0xFF8B5CF6))
          : AppTheme.light(seedColor: const Color(0xFF8B5CF6));
      await tester.pumpWidget(
        _app(
          tasks: _Tasks([
            for (final priority in Priority.values)
              _task(priority.name, priority: priority),
          ]),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Priority: low',
        'Priority: medium',
        'Priority: high',
        'Priority: urgent',
      ]) {
        final text = tester.widget<Text>(find.text(label));
        final badge = tester.widget<Container>(
          find
              .ancestor(of: find.text(label), matching: find.byType(Container))
              .first,
        );
        final tint = (badge.decoration! as BoxDecoration).color!;
        expect(
          _contrast(
            text.style!.color!,
            Color.alphaBlend(tint, theme.colorScheme.surface),
          ),
          greaterThanOrEqualTo(4.5),
          reason: label,
        );
      }
    });
  }

  testWidgets('first-week markers describe time, not inferred activity', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var insightsOpened = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [remindersProvider.overrideWith((ref) async => [])],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FirstWeekPanel(
                settings: UserSettings(
                  hasCompletedOnboarding: true,
                  firstWeekStartDate: DateTime.utc(2025, 3, 8),
                ),
                tasks: const [],
                onOpenTasks: () {},
                onOpenCalendar: () {},
                onPlanTomorrow: () {},
                onOpenInsights: () => insightsOpened = true,
                clock: () => DateTime(2025, 3, 10, 12),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('first-week-day-7')), findsOneWidget);
    expect(
      find.bySemanticsLabel('Día 1: transcurrido desde la configuración'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Día 3: día actual'), findsOneWidget);
    expect(find.bySemanticsLabel('Día 4: próximo'), findsOneWidget);
    expect(
      find.textContaining('la actividad de los demás días es desconocida'),
      findsOneWidget,
    );
    await _tapVisible(tester, find.text('Explorar insights'));
    expect(insightsOpened, isTrue);
    semantics.dispose();
  });

  for (final dark in [false, true]) {
    testWidgets('first-week metrics use legible semantic colors dark=$dark', (
      tester,
    ) async {
      final theme = dark
          ? AppTheme.dark(seedColor: const Color(0xFF8B5CF6))
          : AppTheme.light(seedColor: const Color(0xFF8B5CF6));
      final now = DateTime(2025, 3, 10, 12);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            remindersProvider.overrideWith(
              (ref) async => [_reminder('Today', now)],
            ),
          ],
          child: MaterialApp(
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: FirstWeekPanel(
                  settings: UserSettings(
                    hasCompletedOnboarding: true,
                    firstWeekStartDate: DateTime.utc(2025, 3, 8),
                  ),
                  tasks: [
                    _task('Completed', completed: true),
                    _task('Pending'),
                  ],
                  onOpenTasks: () {},
                  onOpenCalendar: () {},
                  onPlanTomorrow: () {},
                  onOpenInsights: () {},
                  clock: () => now,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final panel = tester.widget<Container>(
        find.byKey(const ValueKey('first-week-panel')),
      );
      final background = (panel.decoration! as BoxDecoration).color!;
      for (final (key, color) in [
        ('completed', theme.extension<AppSemanticColors>()!.success),
        ('pending', theme.colorScheme.error),
        ('reminders', theme.extension<AppSemanticColors>()!.warning),
      ]) {
        final metric = find.byKey(ValueKey('first-week-metric-$key'));
        final value = tester.widget<Text>(
          find.descendant(of: metric, matching: find.text('1')),
        );
        expect(value.style!.color, color);
        expect(_contrast(color, background), greaterThanOrEqualTo(4.5));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('first-week reminder metric does not invent a loading value', (
    tester,
  ) async {
    final reminders = Completer<List<Reminder>>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [remindersProvider.overrideWith((ref) => reminders.future)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FirstWeekPanel(
                settings: UserSettings(
                  hasCompletedOnboarding: true,
                  firstWeekStartDate: DateTime.utc(2025, 3, 8),
                ),
                tasks: const [],
                onOpenTasks: () {},
                onOpenCalendar: () {},
                onPlanTomorrow: () {},
                onOpenInsights: () {},
                clock: () => DateTime(2025, 3, 10, 12),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final metric = find.byKey(const ValueKey('first-week-metric-reminders'));
    expect(find.descendant(of: metric, matching: find.text('0')), findsNothing);
    expect(
      find.descendant(
        of: metric,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    reminders.complete([]);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: metric, matching: find.text('0')),
      findsOneWidget,
    );
  });

  for (final width in [360.0, 390.0]) {
    for (final locale in [const Locale('en'), const Locale('es')]) {
      testWidgets('compact dashboard at $width in ${locale.languageCode}', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final theme = AppTheme.light();
        await tester.pumpWidget(
          _app(
            tasks: _Tasks([_task('Today', due: DateTime.now())]),
            locale: locale,
            disableAnimations: true,
            shellInset: 16,
            theme: theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final strings = lookupAppLocalizations(locale);
        final labels = [
          strings.homeCreateTask,
          strings.homeCreateNote,
          strings.homeCreateReminder,
        ];
        final actions = [
          for (final label in labels)
            find
                .ancestor(of: find.text(label), matching: find.byType(InkWell))
                .first,
        ];
        final sizes = actions.map(tester.getSize).toList();
        final positions = actions.map(tester.getTopLeft).toList();
        expect(sizes.toSet(), hasLength(1));
        expect(sizes.first.height, inInclusiveRange(100, 110));
        expect(positions.map((position) => position.dy).toSet(), hasLength(1));
        expect(positions[0].dx, lessThan(positions[1].dx));
        expect(positions[1].dx, lessThan(positions[2].dx));
        for (final label in labels) {
          final paragraph = tester.getSize(
            find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ),
          );
          expect(paragraph.height, lessThanOrEqualTo(41));
        }
        final ring = tester.getRect(
          find.byKey(const ValueKey('home-daily-progress')),
        );
        final formattedPercent = NumberFormat.decimalPercentPattern(
          locale: locale.toString(),
          decimalDigits: 0,
        ).format(0);
        final percent = tester.getRect(find.text(formattedPercent));
        expect(percent.center.dx, closeTo(ring.center.dx, 0.1));
        expect(percent.center.dy, closeTo(ring.center.dy, 0.1));
        expect(
          ring.right,
          lessThan(
            tester
                .getTopLeft(find.text(strings.homeTodayCompletedCompact(1, 0)))
                .dx,
          ),
        );
        final percentage = tester.widget<Text>(find.text(formattedPercent));
        expect(percentage.style!.fontSize, 28);
        expect(percentage.style!.fontWeight, FontWeight.w600);
        expect(
          tester
              .getSize(find.byKey(const ValueKey('home-progress-card')))
              .height,
          lessThanOrEqualTo(260),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final locale in [const Locale('en'), const Locale('es')]) {
    testWidgets(
      'daily counts fit on one line at 360 in ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final theme = AppTheme.light();
        await tester.pumpWidget(
          _app(
            tasks: _Tasks([
              _task('Done', due: DateTime.now(), completed: true),
            ]),
            locale: locale,
            shellInset: 16,
            disableAnimations: true,
            theme: theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final strings = lookupAppLocalizations(locale);
        for (final label in [
          strings.homeTodayCompletedCompact(1, 1),
          strings.homeTodayPendingCompact(0),
        ]) {
          final size = tester.getSize(
            find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ),
          );
          expect(size.height, lessThanOrEqualTo(17), reason: label);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'quick actions fall back without truncation at large text sizes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(
          tasks: _Tasks([]),
          locale: const Locale('es'),
          textScale: 2,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      final first = find
          .ancestor(
            of: find.text('Crear tarea'),
            matching: find.byType(InkWell),
          )
          .first;
      final last = find
          .ancestor(
            of: find.text('Crear recordatorio'),
            matching: find.byType(InkWell),
          )
          .first;
      expect(
        tester.getTopLeft(last).dy,
        greaterThan(tester.getTopLeft(first).dy),
      );
      expect(tester.getSize(last).height, greaterThanOrEqualTo(48));
      final ring = tester.getRect(
        find.byKey(const ValueKey('home-daily-progress')),
      );
      final details = tester.getRect(find.text('Un nuevo comienzo'));
      expect(details.top, greaterThanOrEqualTo(ring.bottom));
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('seven first-week days fit on one row at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [remindersProvider.overrideWith((ref) async => [])],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: FirstWeekPanel(
                  settings: UserSettings(
                    hasCompletedOnboarding: true,
                    firstWeekStartDate: DateTime.utc(2025, 3, 8),
                  ),
                  tasks: const [],
                  onOpenTasks: () {},
                  onOpenCalendar: () {},
                  onPlanTomorrow: () {},
                  onOpenInsights: () {},
                  clock: () => DateTime(2025, 3, 10, 12),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rects = [
        for (var day = 1; day <= 7; day++)
          tester.getRect(find.byKey(ValueKey('first-week-day-$day'))),
      ];
      expect(rects.map((rect) => rect.top).toSet(), hasLength(1));
      for (var index = 1; index < rects.length; index++) {
        expect(rects[index].left, greaterThanOrEqualTo(rects[index - 1].right));
        expect(rects[index].width, closeTo(rects.first.width, 0.001));
        expect(rects[index].height, closeTo(rects.first.height, 0.001));
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [390.0, 1200.0]) {
    testWidgets('dashboard layout and quick action targets at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(tasks: _Tasks([]), disableAnimations: true));
      await tester.pumpAndSettle();
      final taskHeading = tester.getTopLeft(find.text('Your tasks'));
      final reminderHeading = tester.getTopLeft(
        find.text('Upcoming reminders'),
      );
      if (width < 600) {
        expect(reminderHeading.dx, taskHeading.dx);
        expect(reminderHeading.dy, greaterThan(taskHeading.dy));
      } else {
        expect(reminderHeading.dx, greaterThan(taskHeading.dx));
        expect(reminderHeading.dy, taskHeading.dy);
      }
      for (final label in ['Create Task', 'Create Note', 'Create Reminder']) {
        final action = find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first;
        final size = tester.getSize(action);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(108));
      }
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 360.0, 390.0, 768.0, 1200.0]) {
    for (final dark in [false, true]) {
      testWidgets('renders without overflow at $width, dark=$dark', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          _app(
            tasks: _Tasks([
              _task('A task with a reasonably long title', due: DateTime.now()),
            ]),
            loadReminders: () async => [
              _reminder(
                'Upcoming appointment',
                DateTime.now().add(const Duration(days: 1)),
              ),
            ],
            theme: dark
                ? AppTheme.dark(seedColor: const Color(0xFF8B5CF6))
                : AppTheme.light(seedColor: const Color(0xFF8B5CF6)),
            disableAnimations: true,
            textScale: width == 320 ? 1.4 : 1,
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        expect(find.text('Create Reminder'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(tester.hasRunningAnimations, isFalse);
      });
    }
  }
}
