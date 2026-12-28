import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/home/presentation/screens/home_screen.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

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
}) => Task(
  id: id,
  title: id,
  createdAt: DateTime(2025),
  dueDate: due,
  isCompleted: completed,
  priority: priority,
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
  ThemeData? theme,
  bool disableAnimations = false,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [
    taskControllerProvider.overrideWithValue(TaskController(repository: tasks)),
    if (loadTasks != null) tasksProvider.overrideWith((ref) => loadTasks()),
    remindersProvider.overrideWith(
      (ref) => loadReminders?.call() ?? Future.value([]),
    ),
    categoriesProvider.overrideWith((ref) async => []),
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
    home: const HomeScreen(),
  ),
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('localized progress uses plurals and regional number formats', () {
    final es = lookupAppLocalizations(const Locale('es'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(es.homeTodayCompleted(1, 1), '1 de 1 tarea de hoy completada');
    expect(es.homeTodayCompleted(2, 1), '1 de 2 tareas de hoy completadas');
    expect(en.homeTodayCompleted(1, 1), '1 of 1 task due today completed');
    expect(en.homeTodayCompleted(2, 1), '1 of 2 tasks due today completed');
    expect(es.homeTodayPending(1), '1 tarea pendiente de hoy');
    expect(es.homeTodayPending(2), '2 tareas pendientes de hoy');
    expect(en.homeTodayPending(1), '1 task due today remaining');
    expect(en.homeTodayPending(2), '2 tasks due today remaining');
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
    expect(find.text('Objetivo de hoy'), findsOneWidget);
    expect(find.text('1 de 1 tarea de hoy completada'), findsOneWidget);
    expect(find.text('0 tareas pendientes de hoy'), findsOneWidget);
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
    expect(find.text('0 tasks due today remaining'), findsOneWidget);
  });

  testWidgets('zero progress keeps today counts and accessible indicator', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(tasks: _Tasks([_task('Pending', due: DateTime.now())])),
    );
    await tester.pumpAndSettle();
    expect(find.text('0% complete'), findsOneWidget);
    expect(find.text('0 of 1 task due today completed'), findsOneWidget);
    expect(find.text('1 task due today remaining'), findsOneWidget);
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
      expect(find.text('50% complete'), findsOneWidget);
      expect(find.text('1 of 2 tasks due today completed'), findsOneWidget);
      expect(find.text('1 task due today remaining'), findsOneWidget);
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
      expect(find.text('100% complete'), findsOneWidget);
      expect(find.text('2 of 2 tasks due today completed'), findsOneWidget);
      expect(find.text('0 tasks due today remaining'), findsOneWidget);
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
    expect(find.text('100% complete'), findsOneWidget);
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
        final animation = tester.widget<TweenAnimationBuilder<double>>(
          find.byType(TweenAnimationBuilder<double>).first,
        );
        expect(animation.duration, Duration.zero);
      });
    }
  }
}
