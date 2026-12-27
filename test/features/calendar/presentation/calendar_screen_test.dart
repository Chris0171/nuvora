import 'dart:ui' as ui;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

Widget _app({
  DateTime? initialDate,
  DateTime Function()? clock,
  Brightness brightness = Brightness.light,
  List<Task> tasks = const [],
  Future<List<Task>> Function()? loadTasks,
  List<Reminder> reminders = const [],
  Future<List<Reminder>> Function()? loadReminders,
  TaskController? taskController,
  ReminderController? reminderController,
  Locale locale = const Locale('en'),
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.dark()
      : AppTheme.light();
  return ProviderScope(
    overrides: [
      activeTasksProvider.overrideWith(
        (_) => loadTasks?.call() ?? Future.value(tasks),
      ),
      remindersProvider.overrideWith(
        (_) => loadReminders?.call() ?? Future.value(reminders),
      ),
      if (taskController != null)
        taskControllerProvider.overrideWithValue(taskController),
      if (reminderController != null)
        reminderControllerProvider.overrideWithValue(reminderController),
      categoriesProvider.overrideWith((_) async => const <Category>[]),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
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

class _MemoryTaskRepository implements TaskRepository {
  _MemoryTaskRepository([List<Task> tasks = const []]) : tasks = [...tasks];

  final List<Task> tasks;

  @override
  Future<List<Task>> getTasks() async => List.unmodifiable(tasks);

  @override
  Future<List<Task>> getActiveTasks() async => List.unmodifiable(
    tasks.where((task) => !task.archived && task.deletedAt == null),
  );

  @override
  Future<List<Task>> getArchivedTasks() async => List.unmodifiable(
    tasks.where((task) => task.archived && task.deletedAt == null),
  );

  @override
  Future<List<Task>> searchTasks(String query) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return const [];
    return tasks
        .where(
          (task) =>
              task.deletedAt == null &&
              (task.title.toLowerCase().contains(term) ||
                  (task.description?.toLowerCase().contains(term) ?? false)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> createTask(Task task, {int? expectedDataGeneration}) async =>
      tasks.add(task);

  @override
  Future<void> updateTask(Task task) async {
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index >= 0) tasks[index] = task;
  }

  @override
  Future<void> updateTaskCompletion({
    required String taskId,
    required bool isCompleted,
    int dataGeneration = 0,
  }) async {
    final index = tasks.indexWhere((item) => item.id == taskId);
    if (index >= 0) {
      tasks[index] = tasks[index].copyWith(isCompleted: isCompleted);
    }
  }

  @override
  Future<void> deleteTask(String taskId, {int dataGeneration = 0}) async {
    final index = tasks.indexWhere((item) => item.id == taskId);
    if (index >= 0) {
      tasks[index] = tasks[index].copyWith(deletedAt: DateTime.now());
    }
  }
}

class _MemoryReminderRepository implements ReminderRepository {
  _MemoryReminderRepository([List<Reminder> reminders = const []])
    : reminders = [...reminders];

  final List<Reminder> reminders;

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) async =>
      List.unmodifiable(
        reminders.where((reminder) {
          if (reminder.deletedAt != null) return false;
          if (from != null && reminder.scheduledAt.isBefore(from)) return false;
          if (to != null && reminder.scheduledAt.isAfter(to)) return false;
          return true;
        }),
      );

  @override
  Future<List<Reminder>> searchReminders(String query) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return const [];
    return reminders
        .where(
          (reminder) =>
              reminder.deletedAt == null &&
              (reminder.title.toLowerCase().contains(term) ||
                  (reminder.description?.toLowerCase().contains(term) ??
                      false)),
        )
        .toList(growable: false);
  }

  @override
  Future<Reminder?> getReminderById(String reminderId) async =>
      reminders.where((item) => item.id == reminderId).firstOrNull;

  @override
  Future<List<Reminder>> getRemindersByRelatedItemId(
    String relatedItemId,
  ) async => reminders
      .where(
        (item) => item.relatedItemId == relatedItemId && item.deletedAt == null,
      )
      .toList(growable: false);

  @override
  Future<void> createReminder(
    Reminder reminder, {
    int? expectedDataGeneration,
  }) async => reminders.add(reminder);

  @override
  Future<void> updateReminder(Reminder reminder) async {
    final index = reminders.indexWhere((item) => item.id == reminder.id);
    if (index >= 0) reminders[index] = reminder;
  }

  @override
  Future<void> deleteReminder(
    String reminderId, {
    int dataGeneration = 0,
  }) async {
    final index = reminders.indexWhere((item) => item.id == reminderId);
    if (index >= 0) {
      reminders[index] = reminders[index].copyWith(deletedAt: DateTime.now());
    }
  }

  @override
  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
    int dataGeneration = 0,
  }) async {
    final index = reminders.indexWhere((item) => item.id == reminderId);
    if (index >= 0) {
      reminders[index] = reminders[index].copyWith(isActive: isActive);
    }
  }
}

Reminder _reminder({
  required String id,
  required String title,
  required DateTime scheduledAt,
  String? description,
  String? relatedItemId,
  bool isActive = true,
  bool archived = false,
  DateTime? deletedAt,
}) => Reminder(
  id: id,
  title: title,
  description: description,
  scheduledAt: scheduledAt,
  relatedItemId: relatedItemId,
  type: ReminderType.task,
  isActive: isActive,
  createdAt: DateTime(2026, 6, 1),
  archived: archived,
  deletedAt: deletedAt,
);

String _selectedDateLabel(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('calendar-selected-date-label')))
    .data!;

String _summaryValue(WidgetTester tester, String label) => tester
    .widget<Text>(
      find.byKey(ValueKey('calendar-summary-${label.toLowerCase()}')),
    )
    .data!;

void main() {
  testWidgets('Spanish calendar localizes views, weekdays and task data', (
    tester,
  ) async {
    final date = DateTime(2026, 6, 17);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        locale: const Locale('es'),
        initialDate: date,
        clock: () => date,
        tasks: [_task(id: 'one', title: 'User task', dueDate: date)],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Planificación'), findsOneWidget);
    expect(find.text('Mes'), findsOneWidget);
    expect(find.bySemanticsLabel('lunes'), findsWidgets);
    expect(find.text('User task'), findsOneWidget);
    expect(find.byTooltip('Periodo anterior'), findsOneWidget);
    await tester.tap(find.text('Día'));
    await tester.pumpAndSettle();
    expect(find.text('Añadir tarea'), findsOneWidget);
    expect(find.byTooltip('Marcar User task como completada'), findsOneWidget);
    semantics.dispose();
  });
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
      expect(
        find.byKey(const ValueKey('calendar-reminders-empty')),
        findsOneWidget,
      );
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('calendar-daily-empty')),
        findsOneWidget,
      );
      expect(_summaryValue(tester, 'Pending'), '0');
      expect(_summaryValue(tester, 'Completed'), '0');
      expect(_summaryValue(tester, 'Reminders'), '0');
      expect(
        find.byKey(const ValueKey('calendar-create-task')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-create-reminder')),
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

  testWidgets('month and week navigation handles calendar boundaries', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2025, 1, 31),
        clock: () => DateTime(2025, 1, 31),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('February 28, 2025'));
    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('March 31, 2025'));
    await tester.tap(find.byKey(const ValueKey('calendar-previous')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('February 28, 2025'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2024, 2, 29),
        clock: () => DateTime(2024, 2, 29),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-date-2024-2-29')),
      findsOneWidget,
    );
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-date-2024-2-26')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('calendar-date-2024-3-3')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 1, 1),
        clock: () => DateTime(2026, 1, 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-date-2025-12-29')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('calendar-date-2026-1-4')),
      findsOneWidget,
    );
  });

  testWidgets('calendar views fit a narrow mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 17),
        clock: () => DateTime(2026, 6, 17),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final view in ['Week', 'Day', 'Month']) {
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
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
    'calendar date targets remain at least 48 pixels wide and expose date semantics',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        _app(
          initialDate: DateTime(2026, 6, 16),
          clock: () => DateTime(2026, 6, 16),
          tasks: [
            _task(
              id: 'scaled-task',
              title: 'Scaled task',
              dueDate: DateTime(2026, 6, 16),
            ),
          ],
          reminders: [
            _reminder(
              id: 'scaled-reminder',
              title: 'Scaled reminder',
              scheduledAt: DateTime(2026, 6, 16, 9),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final dateCell = find.byKey(const ValueKey('calendar-date-2026-6-16'));
      expect(tester.getSize(dateCell).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(dateCell).height, greaterThanOrEqualTo(48));

      final dateData = tester.getSemantics(dateCell).getSemanticsData();
      expect(dateData.label, contains('June 16, 2026'));
      expect(dateData.flagsCollection.isButton, isTrue);
      expect(dateData.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(dateData.hasAction(ui.SemanticsAction.tap), isTrue);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semanticsHandle.dispose();
    },
  );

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

  testWidgets(
    'shows scheduled reminders by date and filters inactive records',
    (tester) async {
      final selectedDate = DateTime(2026, 6, 17);
      await tester.pumpWidget(
        _app(
          initialDate: selectedDate,
          clock: () => selectedDate,
          tasks: [
            _task(
              id: 'same-day-task',
              title: 'Same day task',
              dueDate: selectedDate,
            ),
          ],
          reminders: [
            _reminder(
              id: 'late',
              title: 'Later reminder',
              scheduledAt: DateTime(2026, 6, 17, 11, 40),
              relatedItemId: 'repeating-task',
            ),
            _reminder(
              id: 'early',
              title: 'Earlier reminder',
              scheduledAt: DateTime(2026, 6, 17, 8, 15),
              description: 'Take a break',
            ),
            _reminder(
              id: 'next-day',
              title: 'Tomorrow reminder',
              scheduledAt: DateTime(2026, 6, 18, 9, 5),
            ),
            _reminder(
              id: 'inactive',
              title: 'Inactive reminder',
              scheduledAt: selectedDate,
              isActive: false,
            ),
            _reminder(
              id: 'archived-reminder',
              title: 'Archived reminder',
              scheduledAt: selectedDate,
              archived: true,
            ),
            _reminder(
              id: 'deleted-reminder',
              title: 'Deleted reminder',
              scheduledAt: selectedDate,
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
        find.byKey(const ValueKey('calendar-reminder-count-2026-6-17')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-reminder-late')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('calendar-reminder-count-2026-6-17')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.text('Later reminder'), findsOneWidget);
      expect(find.text('Earlier reminder'), findsOneWidget);
      expect(find.text('Inactive reminder'), findsNothing);
      expect(find.text('Archived reminder'), findsNothing);
      expect(find.text('Deleted reminder'), findsNothing);

      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(find.text('Reminders this week (3)'), findsOneWidget);
      expect(find.text('Tomorrow reminder'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-reminder-count-2026-6-18')),
        findsOneWidget,
      );

      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.text('8:15 AM'), findsOneWidget);
      expect(find.text('11:40 AM'), findsOneWidget);
      expect(find.text('Take a break'), findsOneWidget);
      expect(find.text('Tomorrow reminder'), findsNothing);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('calendar-reminder-early')))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('calendar-reminder-late')))
              .dy,
        ),
      );
    },
  );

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

  testWidgets(
    'daily counters and task status actions persist through controller',
    (tester) async {
      final selectedDate = DateTime(2026, 6, 17);
      final repository = _MemoryTaskRepository([
        _task(id: 'pending', title: 'Pending', dueDate: selectedDate),
        _task(
          id: 'completed',
          title: 'Completed',
          dueDate: selectedDate,
          isCompleted: true,
        ),
      ]);
      await tester.pumpWidget(
        _app(
          initialDate: selectedDate,
          clock: () => selectedDate,
          loadTasks: repository.getActiveTasks,
          taskController: TaskController(repository: repository),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();

      expect(_summaryValue(tester, 'Pending'), '1');
      expect(_summaryValue(tester, 'Completed'), '1');
      final pendingToggle = find.byKey(
        const ValueKey('calendar-toggle-task-pending'),
      );
      await tester.ensureVisible(pendingToggle);
      await tester.tap(pendingToggle);
      await tester.pumpAndSettle();
      expect(
        repository.tasks.firstWhere((task) => task.id == 'pending').isCompleted,
        isTrue,
      );
      expect(_summaryValue(tester, 'Pending'), '0');
      expect(_summaryValue(tester, 'Completed'), '2');

      final completedToggle = find.byKey(
        const ValueKey('calendar-toggle-task-completed'),
      );
      await tester.ensureVisible(completedToggle);
      await tester.tap(completedToggle);
      await tester.pumpAndSettle();
      expect(
        repository.tasks
            .firstWhere((task) => task.id == 'completed')
            .isCompleted,
        isFalse,
      );
      expect(_summaryValue(tester, 'Pending'), '1');
      expect(_summaryValue(tester, 'Completed'), '1');
    },
  );

  testWidgets('daily reminder action toggles active state and summary', (
    tester,
  ) async {
    final selectedDate = DateTime(2026, 6, 17);
    final repository = _MemoryReminderRepository([
      _reminder(
        id: 'active',
        title: 'Active reminder',
        scheduledAt: DateTime(2026, 6, 17, 9),
      ),
      _reminder(
        id: 'inactive',
        title: 'Inactive reminder',
        scheduledAt: DateTime(2026, 6, 17, 10),
        isActive: false,
      ),
    ]);
    await tester.pumpWidget(
      _app(
        initialDate: selectedDate,
        clock: () => selectedDate,
        loadReminders: repository.getReminders,
        reminderController: ReminderController(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();

    expect(_summaryValue(tester, 'Reminders'), '1');
    expect(find.text('Inactive'), findsOneWidget);
    final activeToggle = find.byKey(
      const ValueKey('calendar-toggle-reminder-active'),
    );
    await tester.ensureVisible(activeToggle);
    await tester.tap(activeToggle);
    await tester.pumpAndSettle();
    expect(
      repository.reminders
          .firstWhere((reminder) => reminder.id == 'active')
          .isActive,
      isFalse,
    );
    expect(_summaryValue(tester, 'Reminders'), '0');

    final inactiveToggle = find.byKey(
      const ValueKey('calendar-toggle-reminder-inactive'),
    );
    await tester.ensureVisible(inactiveToggle);
    await tester.tap(inactiveToggle);
    await tester.pumpAndSettle();
    expect(
      repository.reminders
          .firstWhere((reminder) => reminder.id == 'inactive')
          .isActive,
      isTrue,
    );
    expect(_summaryValue(tester, 'Reminders'), '1');
  });

  testWidgets('daily quick actions create entities with the selected date', (
    tester,
  ) async {
    final selectedDate = DateTime(2026, 6, 17);
    final taskRepository = _MemoryTaskRepository();
    final reminderRepository = _MemoryReminderRepository();
    await tester.pumpWidget(
      _app(
        initialDate: selectedDate,
        clock: () => selectedDate,
        loadTasks: taskRepository.getActiveTasks,
        loadReminders: reminderRepository.getReminders,
        taskController: TaskController(repository: taskRepository),
        reminderController: ReminderController(repository: reminderRepository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('calendar-create-task')));
    await tester.pumpAndSettle();
    expect(find.byType(CreateTaskScreen), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('create-task-due-date-label')),
          )
          .data,
      'Jun 17, 2026',
    );
    await tester.enterText(find.byType(TextFormField).first, 'Created task');
    await tester.ensureVisible(find.text('Create Task'));
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();
    expect(taskRepository.tasks.single.dueDate, selectedDate);
    expect(find.text('Created task'), findsOneWidget);
    expect(_summaryValue(tester, 'Pending'), '1');

    await tester.ensureVisible(
      find.byKey(const ValueKey('calendar-create-reminder')),
    );
    await tester.tap(find.byKey(const ValueKey('calendar-create-reminder')));
    await tester.pumpAndSettle();
    expect(find.byType(CreateReminderScreen), findsOneWidget);
    final reminderDateLabel = MaterialLocalizations.of(
      tester.element(find.byType(CreateReminderScreen)),
    ).formatMediumDate(selectedDate);
    expect(find.text(reminderDateLabel), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Created reminder',
    );
    final saveReminder = find.widgetWithText(ElevatedButton, 'Create Reminder');
    await tester.ensureVisible(saveReminder);
    await tester.tap(saveReminder);
    await tester.pumpAndSettle();
    expect(reminderRepository.reminders.single.scheduledAt.year, 2026);
    expect(reminderRepository.reminders.single.scheduledAt.month, 6);
    expect(reminderRepository.reminders.single.scheduledAt.day, 17);
    expect(find.text('Created reminder'), findsOneWidget);
    expect(_summaryValue(tester, 'Reminders'), '1');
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
    await tester.tap(find.text('Day'));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('calendar-tasks-loading')),
      findsAtLeastNWidgets(1),
    );

    completer.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-tasks-error')),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows reminder loading and error states', (tester) async {
    final completer = Completer<List<Reminder>>();
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 17),
        loadReminders: () => completer.future,
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Day'));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('calendar-reminders-loading')),
      findsAtLeastNWidgets(1),
    );

    completer.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-reminders-error')),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'editing a reminder refreshes Calendar once and preserves its selection',
    (tester) async {
      final repository = _MemoryReminderRepository([
        _reminder(
          id: 'edit',
          title: 'Edit reminder',
          scheduledAt: DateTime(2026, 6, 17, 9),
        ),
      ]);
      var reminderLoads = 0;
      final container = ProviderContainer(
        overrides: [
          activeTasksProvider.overrideWith((_) async => const <Task>[]),
          remindersProvider.overrideWith((_) async {
            reminderLoads++;
            return repository.getReminders();
          }),
          reminderControllerProvider.overrideWithValue(
            ReminderController(repository: repository),
          ),
          categoriesProvider.overrideWith((_) async => const <Category>[]),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: CalendarScreen(
              initialDate: DateTime(2026, 6, 17),
              clock: () => DateTime(2026, 6, 17),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final reminderTile = find.byKey(const ValueKey('calendar-reminder-edit'));
      await tester.ensureVisible(reminderTile);
      await tester.tap(reminderTile);
      await tester.pumpAndSettle();
      expect(find.byType(CreateReminderScreen), findsOneWidget);

      final reminderDateLabel = MaterialLocalizations.of(
        tester.element(find.byType(CreateReminderScreen)),
      ).formatMediumDate(DateTime(2026, 6, 17));
      await tester.tap(find.widgetWithText(OutlinedButton, reminderDateLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('18'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final updateReminder = find.widgetWithText(
        ElevatedButton,
        'Update Reminder',
      );
      await tester.ensureVisible(updateReminder);
      await tester.tap(updateReminder);
      await tester.pumpAndSettle();

      expect(repository.reminders.single.scheduledAt.day, 18);
      expect(reminderLoads, 2);
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-reminder-count-2026-6-17')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('calendar-reminder-count-2026-6-18')),
        findsOneWidget,
      );
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));
    },
  );

  testWidgets('moves a task marker when its due date changes', (tester) async {
    var tasks = [
      _task(id: 'moving', title: 'Moving task', dueDate: DateTime(2026, 6, 17)),
    ];
    final container = ProviderContainer(
      overrides: [
        activeTasksProvider.overrideWith((_) async => tasks),
        remindersProvider.overrideWith((_) async => const <Reminder>[]),
        categoriesProvider.overrideWith((_) async => const <Category>[]),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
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
