import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/features/calendar/presentation/screens/calendar_screen.dart';

Widget _app({
  DateTime? initialDate,
  DateTime Function()? clock,
  Brightness brightness = Brightness.light,
  List<Task> tasks = const [],
  Future<List<Task>> Function()? loadTasks,
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.dark()
      : AppTheme.light();
  return ProviderScope(
    overrides: [
      activeTasksProvider.overrideWith(
        (_) => loadTasks?.call() ?? Future.value(tasks),
      ),
      categoriesProvider.overrideWith((_) async => const <Category>[]),
    ],
    child: MaterialApp(
      theme: theme,
      home: CalendarScreen(initialDate: initialDate, clock: clock),
    ),
  );
}

Task _task({
  required String id,
  required String title,
  DateTime? dueDate,
  bool isCompleted = false,
  bool archived = false,
  DateTime? deletedAt,
  Priority priority = Priority.medium,
}) => Task(
  id: id,
  title: title,
  createdAt: DateTime(2026, 6, 1),
  dueDate: dueDate,
  isCompleted: isCompleted,
  priority: priority,
  repeatType: RepeatType.none,
  archived: archived,
  deletedAt: deletedAt,
);

String _selectedDateLabel(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('calendar-selected-date-label')))
    .data!;

void main() {
  testWidgets(
    'renders a six-week month grid and highlights today and selection',
    (tester) async {
      final today = DateTime(2026, 6, 15);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(initialDate: today, clock: () => today));
      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('June 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-month-grid')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-date-2026-6-15')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-tasks-empty')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selecting dates updates month and remains consistent across views',
    (tester) async {
      await tester.pumpWidget(
        _app(
          initialDate: DateTime(2026, 6, 15),
          clock: () => DateTime(2026, 8, 20),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('calendar-date-2026-6-17')));
      await tester.pumpAndSettle();
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-week-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-day-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-month-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));
    },
  );

  testWidgets('period controls navigate by month, week and day', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 15),
        clock: () => DateTime(2026, 8, 20),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(find.text('July 15, 2026'), findsNothing);
    expect(find.text('July 2026'), findsOneWidget);
    expect(_selectedDateLabel(tester), contains('July 15, 2026'));

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('July 22, 2026'));

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-previous')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('July 21, 2026'));
  });

  testWidgets('Today returns to the injected current date', (tester) async {
    final today = DateTime(2026, 8, 20);
    await tester.pumpWidget(
      _app(initialDate: DateTime(2026, 6, 15), clock: () => today),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-today')));
    await tester.pumpAndSettle();

    expect(find.text('August 2026'), findsOneWidget);
    expect(_selectedDateLabel(tester), contains('August 20, 2026'));
  });

  testWidgets('renders in light and dark themes', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        _app(initialDate: DateTime(2026, 6, 15), brightness: brightness),
      );
      await tester.pumpAndSettle();
      expect(find.text('Calendar'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(CalendarScreen))).brightness,
        brightness,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'shows dated tasks and excludes undated, archived, deleted tasks',
    (tester) async {
      final selectedDate = DateTime(2026, 6, 17);
      await tester.pumpWidget(
        _app(
          initialDate: selectedDate,
          clock: () => selectedDate,
          tasks: [
            _task(
              id: 'pending',
              title: 'Pending task',
              dueDate: DateTime(2026, 6, 17, 18),
              priority: Priority.high,
            ),
            _task(
              id: 'completed',
              title: 'Completed task',
              dueDate: DateTime(2026, 6, 17),
              isCompleted: true,
            ),
            _task(id: 'undated', title: 'Undated task'),
            _task(
              id: 'archived',
              title: 'Archived task',
              dueDate: selectedDate,
              archived: true,
            ),
            _task(
              id: 'deleted',
              title: 'Deleted task',
              dueDate: selectedDate,
              deletedAt: selectedDate,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('calendar-task-count-2026-6-17')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('calendar-task-count-2026-6-17')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.text('Pending task'), findsOneWidget);
      expect(find.text('Completed task'), findsOneWidget);
      expect(find.text('HIGH'), findsOneWidget);
      expect(find.text('Undated task'), findsNothing);
      expect(find.text('Archived task'), findsNothing);
      expect(find.text('Deleted task'), findsNothing);
      expect(
        tester.widget<Text>(find.text('Completed task')).style?.decoration,
        TextDecoration.lineThrough,
      );
    },
  );

  testWidgets('groups week tasks by due date', (tester) async {
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 17),
        clock: () => DateTime(2026, 6, 17),
        tasks: [
          _task(
            id: 'wed',
            title: 'Wednesday task',
            dueDate: DateTime(2026, 6, 17),
          ),
          _task(
            id: 'thu',
            title: 'Thursday task',
            dueDate: DateTime(2026, 6, 18),
            isCompleted: true,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    expect(find.text('Tasks this week (2)'), findsOneWidget);
    expect(find.text('Wednesday task'), findsOneWidget);
    expect(find.text('Thursday task'), findsOneWidget);
  });

  testWidgets('opens the existing task detail screen', (tester) async {
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 17),
        clock: () => DateTime(2026, 6, 17),
        tasks: [
          _task(
            id: 'detail',
            title: 'Open this task',
            dueDate: DateTime(2026, 6, 17),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final taskFinder = find.byKey(const ValueKey('calendar-task-detail'));
    await tester.ensureVisible(taskFinder);
    await tester.tap(taskFinder);
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('calendar-month-view')), findsOneWidget);
    expect(_selectedDateLabel(tester), contains('June 17, 2026'));
  });

  testWidgets('shows loading and recoverable error states', (tester) async {
    final completer = Completer<List<Task>>();
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 17),
        loadTasks: () => completer.future,
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('calendar-tasks-loading')),
      findsOneWidget,
    );

    completer.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('calendar-tasks-error')), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('moves a task marker when its due date changes', (tester) async {
    var tasks = [
      _task(id: 'moving', title: 'Moving task', dueDate: DateTime(2026, 6, 17)),
    ];
    final container = ProviderContainer(
      overrides: [
        activeTasksProvider.overrideWith((_) async => tasks),
        categoriesProvider.overrideWith((_) async => const <Category>[]),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: CalendarScreen(
            initialDate: DateTime(2026, 6, 17),
            clock: () => DateTime(2026, 6, 17),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-task-count-2026-6-17')),
      findsOneWidget,
    );

    tasks = [tasks.single.copyWith(dueDate: DateTime(2026, 6, 18))];
    container.invalidate(activeTasksProvider);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('calendar-task-count-2026-6-17')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('calendar-task-count-2026-6-18')),
      findsOneWidget,
    );
  });
}
