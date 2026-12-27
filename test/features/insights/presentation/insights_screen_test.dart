import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';
import 'package:nuvora/features/insights/presentation/screens/insights_screen.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

Widget _app({
  required Future<List<Task>> Function() loadTasks,
  required Future<List<Note>> Function() loadNotes,
  Future<List<Reminder>> Function()? loadReminders,
  InsightsSnapshotRepository? snapshotRepository,
  List<Category> categories = const [],
  VoidCallback? onOpenTasks,
  VoidCallback? onOpenCalendar,
  Locale locale = const Locale('en'),
}) {
  final reminderLoader = loadReminders ?? () async => <Reminder>[];
  return ProviderScope(
    overrides: [
      tasksProvider.overrideWith((ref) => loadTasks()),
      activeTasksProvider.overrideWith((ref) => loadTasks()),
      categoriesProvider.overrideWith((ref) async => categories),
      unfilteredActiveNotesProvider.overrideWith((ref) => loadNotes()),
      remindersProvider.overrideWith((ref) => reminderLoader()),
      insightsSnapshotRepositoryProvider.overrideWithValue(
        snapshotRepository ?? _RecordingSnapshotRepository(),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: InsightsScreen(
        onOpenTasks: onOpenTasks,
        onOpenCalendar: onOpenCalendar,
      ),
    ),
  );
}

void main() {
  testWidgets('changes metrics and dynamic recommendations immediately', (
    tester,
  ) async {
    final now = DateTime.now();
    final tasks = [
      for (var index = 0; index < 5; index++)
        Task(
          id: '$index',
          title: 'User task $index',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        ),
    ];
    await tester.pumpWidget(
      _app(
        loadTasks: () async => tasks,
        loadNotes: () async => [],
        locale: const Locale('es'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Métricas de productividad'), findsOneWidget);
    expect(find.text('Revisa tus tareas pendientes'), findsOneWidget);
    expect(find.textContaining('Sin categoría'), findsWidgets);

    await tester.pumpWidget(
      _app(
        loadTasks: () async => tasks,
        loadNotes: () async => [],
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Productivity metrics'), findsOneWidget);
    expect(find.text('Review your pending tasks'), findsOneWidget);
    expect(find.text('Revisa tus tareas pendientes'), findsNothing);
  });

  testWidgets('historical period controls use Spanish labels', (tester) async {
    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        locale: const Locale('es'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Instantáneas históricas'), findsOneWidget);
    expect(find.text('Recomendaciones'), findsOneWidget);
    expect(
      find.text(
        'No hay suficientes datos actuales de tareas o recordatorios para sugerir una acción.',
      ),
      findsOneWidget,
    );
    expect(find.text('Semana'), findsOneWidget);
    expect(find.byTooltip('día anterior'), findsOneWidget);
    expect(
      find.text('No hay instantáneas registradas para este periodo.'),
      findsWidgets,
    );
  });
  testWidgets('keeps insights loading until task data is available', (
    tester,
  ) async {
    final tasks = Completer<List<Task>>();

    await tester.pumpWidget(
      _app(loadTasks: () => tasks.future, loadNotes: () async => []),
    );
    await tester.pump();

    expect(find.text('Loading insights...'), findsOneWidget);
    expect(find.text('Your productivity journey starts here'), findsNothing);

    tasks.complete([]);
    await tester.pumpAndSettle();

    expect(find.text('Your productivity journey starts here'), findsOneWidget);
    expect(find.text('Recommendations'), findsOneWidget);
    expect(
      find.text(
        'There is not enough current task or reminder data to suggest an action.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('waits for reminders before calculating insights', (
    tester,
  ) async {
    final reminders = Completer<List<Reminder>>();
    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        loadReminders: () => reminders.future,
      ),
    );
    await tester.pump();

    expect(find.text('Loading insights...'), findsOneWidget);

    reminders.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('Your productivity journey starts here'), findsOneWidget);
  });

  testWidgets('renders metrics computed from persisted module providers', (
    tester,
  ) async {
    final now = DateTime.now();
    final tasks = [
      Task(
        id: 'completed',
        title: 'Completed task',
        createdAt: now,
        updatedAt: now,
        isCompleted: true,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
      Task(
        id: 'pending',
        title: 'Pending task',
        createdAt: now,
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
    ];
    final notes = [
      Note(
        id: 'note',
        title: 'Idea',
        content: 'A real note',
        createdAt: now,
        isPinned: false,
      ),
    ];
    final reminders = [
      Reminder(
        id: 'reminder',
        title: 'Review task',
        scheduledAt: now,
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      ),
    ];

    await tester.pumpWidget(
      _app(
        loadTasks: () async => tasks,
        loadNotes: () async => notes,
        loadReminders: () async => reminders,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsWidgets);
    expect(find.text('12 / 100'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Consistency'), findsOneWidget);
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('Uncategorized'), findsWidgets);
  });

  testWidgets('compares latest snapshots without claiming completion events', (
    tester,
  ) async {
    final today = DateTime.now();
    final currentDay = DateTime(today.year, today.month, today.day);
    final repository = _RecordingSnapshotRepository(
      snapshots: [
        _snapshot(
          currentDay.subtract(const Duration(days: 1)),
          4,
          completedTasks: 1,
        ),
        _snapshot(currentDay, 5, completedTasks: 3),
      ],
    );

    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        snapshotRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Completed-task state change'), findsOneWidget);
    expect(
      find.textContaining('State differences are not completion events.'),
      findsOneWidget,
    );
    expect(find.textContaining('+2 (+200.0%)'), findsOneWidget);
  });

  testWidgets('shows a retryable error instead of empty insight data', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        loadTasks: () async => throw StateError('unavailable'),
        loadNotes: () async => [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load insights'), findsOneWidget);
    expect(find.text('Could not load tasks.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Your productivity journey starts here'), findsNothing);
  });

  testWidgets('period selector navigates and returns to the current period', (
    tester,
  ) async {
    final repository = _RecordingSnapshotRepository();
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        snapshotRepository: repository,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      repository.queries,
      contains((
        AnalyticsPeriod.dateKeyFor(now),
        AnalyticsPeriod.dateKeyFor(now),
      )),
    );

    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    final previousDay = DateTime(now.year, now.month, now.day - 1);
    expect(
      repository.queries,
      contains((
        AnalyticsPeriod.dateKeyFor(previousDay),
        AnalyticsPeriod.dateKeyFor(previousDay),
      )),
    );

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(
      repository.queries,
      contains((
        AnalyticsPeriod.dateKeyFor(DateTime.now()),
        AnalyticsPeriod.dateKeyFor(DateTime.now()),
      )),
    );
    final nextDayButton = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Next day',
    );
    expect(tester.widget<IconButton>(nextDayButton).onPressed, isNull);
  });

  testWidgets('shows partial snapshot coverage and the latest state only', (
    tester,
  ) async {
    final now = DateTime.now();
    final week = AnalyticsPeriod(type: AnalyticsPeriodType.week, anchor: now);
    final repository = _RecordingSnapshotRepository(
      snapshots: [
        _snapshot(
          DateTime(
            week.startDate.year,
            week.startDate.month,
            week.startDate.day,
          ),
          2,
        ),
        _snapshot(
          DateTime(
            week.startDate.year,
            week.startDate.month,
            week.startDate.day + 2,
          ),
          3,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        snapshotRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Week'));
    await tester.pumpAndSettle();

    expect(find.text('Recorded completion state · week'), findsOneWidget);
    expect(find.text('Partial data'), findsOneWidget);
    expect(find.text('2 of 7 days with snapshots.'), findsOneWidget);
    expect(find.textContaining('Latest recorded state · '), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(
      find.text(
        'Showing the last snapshot in this period; metrics are not summed.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows evidence and opens Tasks from an overdue recommendation', (
    tester,
  ) async {
    final now = DateTime.now();
    var openedTasks = false;
    final tasks = List.generate(
      3,
      (index) => Task(
        id: 'overdue-$index',
        title: 'Overdue task $index',
        createdAt: now,
        dueDate: now.subtract(const Duration(days: 1)),
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
    );

    await tester.pumpWidget(
      _app(
        loadTasks: () async => tasks,
        loadNotes: () async => [],
        onOpenTasks: () => openedTasks = true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review overdue tasks'), findsOneWidget);
    expect(find.textContaining('3 active tasks'), findsOneWidget);
    await tester.ensureVisible(find.text('Review Tasks'));
    await tester.tap(find.text('Review Tasks'));
    expect(openedTasks, isTrue);
  });

  testWidgets('opens Calendar from an upcoming-reminders recommendation', (
    tester,
  ) async {
    final now = DateTime.now();
    var openedCalendar = false;
    final reminders = List.generate(
      3,
      (index) => Reminder(
        id: 'upcoming-$index',
        title: 'Upcoming reminder $index',
        scheduledAt: now.add(Duration(days: index + 1)),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      ),
    );

    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        loadReminders: () async => reminders,
        onOpenCalendar: () => openedCalendar = true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Several reminders are coming up'), findsOneWidget);
    await tester.ensureVisible(find.text('Open Calendar'));
    await tester.tap(find.text('Open Calendar'));
    expect(openedCalendar, isTrue);
  });

  testWidgets('does not use current task state for a historical period', (
    tester,
  ) async {
    final now = DateTime.now();
    final tasks = List.generate(
      5,
      (index) => Task(
        id: 'pending-$index',
        title: 'Pending task $index',
        createdAt: now,
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
    );

    await tester.pumpWidget(
      _app(loadTasks: () async => tasks, loadNotes: () async => []),
    );
    await tester.pumpAndSettle();
    expect(find.text('Review your pending tasks'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();

    expect(find.text('Review your pending tasks'), findsNothing);
    expect(
      find.textContaining(
        'Historical snapshots do not provide complete coverage',
      ),
      findsOneWidget,
    );
  });
}

class _RecordingSnapshotRepository implements InsightsSnapshotRepository {
  _RecordingSnapshotRepository({this.snapshots = const []});

  final List<InsightsSnapshot> snapshots;
  final List<(String?, String?)> queries = [];

  @override
  Future<int> getDataGeneration() async => 0;

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async => true;

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async => null;

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async {
    queries.add((fromPeriodDate, toPeriodDate));
    return snapshots.where((snapshot) {
      return (fromPeriodDate == null ||
              snapshot.periodDate.compareTo(fromPeriodDate) >= 0) &&
          (toPeriodDate == null ||
              snapshot.periodDate.compareTo(toPeriodDate) <= 0);
    }).toList();
  }
}

InsightsSnapshot _snapshot(
  DateTime capturedAt,
  int totalTasks, {
  int? completedTasks,
}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(capturedAt);
  final completed = completedTasks ?? totalTasks;
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: capturedAt,
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: completed,
    pendingTasks: totalTasks - completed,
    completionRate: totalTasks == 0 ? 0 : completed / totalTasks,
    productivityScore: 0,
    completedThisWeek: 0,
    createdNotesThisWeek: 0,
    weeklyProductivity: 0,
    totalNotes: 0,
    totalReminders: 0,
    activeReminders: 0,
    inactiveReminders: 0,
  );
}
