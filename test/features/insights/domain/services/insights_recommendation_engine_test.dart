import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insight_recommendation.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/insights/domain/services/insights_recommendation_engine.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations_en.dart';
import 'package:nuvora/l10n/generated/app_localizations_es.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('es');
  });
  const engine = InsightsRecommendationEngine();
  final now = DateTime(2025, 3, 12, 12);

  test('localizes task and reminder advice without changing selection', () {
    final tasks = [
      for (var index = 0; index < 5; index++)
        _task(
          id: '$index',
          now: now,
          dueDate: index < 3 ? now.subtract(const Duration(days: 1)) : null,
          priority: index < 3 ? Priority.high : Priority.medium,
          categoryId: 'custom',
        ),
    ];
    final metrics = _metrics(now: now, activeTasks: tasks);
    final categories = [const Category(id: 'custom', name: 'Unknown category')];
    final en = engine.generate(
      metrics: metrics,
      activeTasks: tasks,
      categories: categories,
      reminders: const [],
      now: now,
      localizations: AppLocalizationsEn(),
    );
    final es = engine.generate(
      metrics: metrics,
      activeTasks: tasks,
      categories: categories,
      reminders: const [],
      now: now,
      localizations: AppLocalizationsEs(),
    );
    expect(
      es.recommendations.map((r) => r.id),
      en.recommendations.map((r) => r.id),
    );
    final category = es.recommendations.firstWhere(
      (r) => r.id == 'tasks.category_backlog',
    );
    expect(category.title, contains('Unknown category'));
    expect(category.explanation, contains('5 tareas activas pendientes'));
    expect(es.recommendations.first.title, 'Revisa las tareas vencidas');
    expect(
      es.recommendations.first.evidence.first.source,
      'Tareas activas actuales y fechas de vencimiento',
    );

    final reminders = [
      for (var i = 0; i < 2; i++)
        _reminder(
          id: 'past$i',
          scheduledAt: now.subtract(const Duration(hours: 1)),
          now: now,
        ),
      for (var i = 0; i < 3; i++)
        _reminder(
          id: 'future$i',
          scheduledAt: now.add(Duration(days: i + 1)),
          now: now,
        ),
    ];
    final reminderResult = engine.generate(
      metrics: _metrics(now: now),
      activeTasks: const [],
      categories: const [],
      reminders: reminders,
      now: now,
      localizations: AppLocalizationsEs(),
    );
    expect(
      reminderResult.recommendations.map((r) => r.title),
      containsAll([
        'Revisa los recordatorios vencidos',
        'Hay varios recordatorios próximos',
      ]),
    );
    expect(
      reminderResult.recommendations.first.actionLabel,
      'Abrir calendario',
    );
  });

  test(
    'localizes trend numbers, dates and evidence without changing rules',
    () {
      final period = _day(now.subtract(const Duration(days: 1)));
      final metrics = _metrics(
        now: now,
        selectedPeriod: period,
        selectedSnapshots: [
          _snapshot(
            capturedAt: period.startDate,
            totalTasks: 6,
            completedTasks: 4,
          ),
        ],
        comparisonSnapshots: [
          _snapshot(
            capturedAt: period.shift(-1).startDate,
            totalTasks: 6,
            completedTasks: 2,
          ),
        ],
      );
      final result = engine.generate(
        metrics: metrics,
        activeTasks: const [],
        categories: const [],
        reminders: const [],
        now: now,
        localizations: AppLocalizationsEs(),
      );
      final recommendation = result.recommendations.single;
      expect(recommendation.id, 'trends.task_state_change');
      expect(recommendation.explanation, contains('33,3 puntos porcentuales'));
      expect(
        recommendation.evidence.first.label,
        'Tasa de finalización registrada',
      );
      expect(recommendation.evidence[1].value, contains('mar'));
    },
  );

  test('localizes focus labels without translating user category names', () {
    final tasks = List.generate(
      5,
      (index) => _task(id: '$index', now: now, isCompleted: true),
    );
    FocusMetric focus(String? categoryId, String label) => FocusMetric(
      asOfPeriod: _day(now),
      availability: ProductivityMetricAvailability.available,
      explanation: '',
      completedTaskCount: 5,
      categories: [
        FocusCategoryDistribution(
          categoryId: categoryId,
          label: label,
          taskCount: 5,
          share: 1,
        ),
      ],
    );
    InsightRecommendation recommendation(
      String? categoryId,
      String label,
      List<Category> categories,
    ) => engine
        .generate(
          metrics: _metrics(
            now: now,
            activeTasks: tasks,
            focus: focus(categoryId, label),
          ),
          activeTasks: tasks,
          categories: categories,
          reminders: const [],
          now: now,
          localizations: AppLocalizationsEs(),
        )
        .recommendations
        .single;

    expect(
      recommendation('custom', 'Unknown category', const [
        Category(id: 'custom', name: 'Unknown category'),
      ]).evidence.single.label,
      'Unknown category',
    );
    expect(
      recommendation(null, 'Uncategorized', const []).evidence.single.label,
      'Sin categoría',
    );
    expect(
      recommendation(
        'missing',
        'Unknown category',
        const [],
      ).evidence.single.label,
      'Categoría desconocida',
    );
    expect(
      AppLocalizationsEn().insightsRecOfTotal(10000, 12000),
      '10,000 of 12,000',
    );
    expect(
      AppLocalizationsEs().insightsRecOfTotal(10000, 12000),
      '10.000 de 12.000',
    );
    expect(
      AppLocalizationsEs().insightsRecordedCoverage(1, 1),
      contains('1 día.'),
    );
    expect(
      AppLocalizationsEn().insightsRecordedCoverage(1, 1),
      contains('1 day.'),
    );
  });

  test('generates evidence-backed recommendations and caps their number', () {
    final tasks = [
      for (var index = 0; index < 5; index++)
        _task(
          id: 'pending-$index',
          now: now,
          dueDate: index < 3 ? now.subtract(const Duration(days: 1)) : null,
          priority: index < 3 ? Priority.high : Priority.medium,
          categoryId: 'work',
        ),
      for (var index = 0; index < 5; index++)
        _task(
          id: 'completed-$index',
          now: now,
          isCompleted: true,
          categoryId: 'focus',
        ),
    ];
    final reminders = [
      for (var index = 0; index < 2; index++)
        _reminder(
          id: 'overdue-$index',
          scheduledAt: now.subtract(const Duration(hours: 1)),
          now: now,
        ),
      for (var index = 0; index < 3; index++)
        _reminder(
          id: 'upcoming-$index',
          scheduledAt: now.add(Duration(days: index + 1)),
          now: now,
        ),
    ];
    final result = engine.generate(
      metrics: _metrics(now: now, activeTasks: tasks),
      activeTasks: tasks,
      categories: const [
        Category(id: 'work', name: 'Work'),
        Category(id: 'focus', name: 'Research'),
      ],
      reminders: reminders,
      now: now,
    );

    expect(result.state, InsightsRecommendationState.available);
    expect(result.recommendations, hasLength(4));
    expect(
      result.recommendations.map((recommendation) => recommendation.id).toSet(),
      hasLength(4),
    );
    expect(
      result.recommendations.take(2).map((recommendation) => recommendation.id),
      containsAll(['tasks.overdue', 'reminders.overdue']),
    );
    expect(
      result.recommendations
          .firstWhere((recommendation) => recommendation.id == 'tasks.overdue')
          .evidence
          .single
          .value,
      '3',
    );
    expect(
      result.recommendations.every(
        (recommendation) => recommendation.generatedAt == now,
      ),
      isTrue,
    );
  });

  test('does not create advice below thresholds when current data exists', () {
    final tasks = [
      _task(
        id: 'pending-1',
        now: now,
        dueDate: now.subtract(const Duration(days: 1)),
        priority: Priority.high,
      ),
      _task(id: 'pending-2', now: now, priority: Priority.high),
    ];
    final result = engine.generate(
      metrics: _metrics(now: now, activeTasks: tasks),
      activeTasks: tasks,
      categories: const [],
      reminders: [
        _reminder(
          id: 'overdue',
          scheduledAt: now.subtract(const Duration(hours: 1)),
          now: now,
        ),
        _reminder(
          id: 'upcoming-1',
          scheduledAt: now.add(const Duration(days: 1)),
          now: now,
        ),
        _reminder(
          id: 'upcoming-2',
          scheduledAt: now.add(const Duration(days: 2)),
          now: now,
        ),
      ],
      now: now,
    );

    expect(result.state, InsightsRecommendationState.noRecommendations);
    expect(result.recommendations, isEmpty);
  });

  test(
    'does not infer overdue reminders from inactive, archived, deleted, or recurring reminders',
    () {
      final recurringTask = _task(
        id: 'recurring-task',
        now: now,
        repeatType: RepeatType.weekly,
      );
      final result = engine.generate(
        metrics: _metrics(now: now, activeTasks: [recurringTask]),
        activeTasks: [recurringTask],
        categories: const [],
        reminders: [
          for (var index = 0; index < 3; index++)
            _reminder(
              id: 'recurring-$index',
              scheduledAt: now.subtract(const Duration(days: 1)),
              now: now,
              relatedItemId: recurringTask.id,
            ),
          for (var index = 0; index < 3; index++)
            _reminder(
              id: 'inactive-$index',
              scheduledAt: now.subtract(const Duration(days: 1)),
              now: now,
              isActive: false,
            ),
          for (var index = 0; index < 3; index++)
            _reminder(
              id: 'archived-$index',
              scheduledAt: now.subtract(const Duration(days: 1)),
              now: now,
              archived: true,
            ),
          for (var index = 0; index < 3; index++)
            _reminder(
              id: 'deleted-$index',
              scheduledAt: now.subtract(const Duration(days: 1)),
              now: now,
              deletedAt: now,
            ),
        ],
        now: now,
      );

      expect(result.recommendations, isEmpty);
      expect(result.state, InsightsRecommendationState.noRecommendations);
    },
  );

  test('offers the calendar for a cluster of upcoming reminders', () {
    final result = engine.generate(
      metrics: _metrics(now: now),
      activeTasks: const [],
      categories: const [],
      reminders: [
        for (var index = 0; index < 3; index++)
          _reminder(
            id: 'upcoming-$index',
            scheduledAt: now.add(Duration(days: index + 1)),
            now: now,
          ),
      ],
      now: now,
    );

    expect(result.recommendations, hasLength(1));
    expect(result.recommendations.single.id, 'reminders.upcoming_cluster');
    expect(
      result.recommendations.single.action,
      InsightRecommendationAction.calendar,
    );
  });

  test('reports category concentration only with a sufficient sample', () {
    final focus = FocusMetric(
      asOfPeriod: _day(now),
      availability: ProductivityMetricAvailability.available,
      explanation: 'Current completed tasks',
      completedTaskCount: 5,
      categories: const [
        FocusCategoryDistribution(
          categoryId: 'research',
          label: 'Research',
          taskCount: 4,
          share: 0.8,
        ),
        FocusCategoryDistribution(
          categoryId: 'admin',
          label: 'Admin',
          taskCount: 1,
          share: 0.2,
        ),
      ],
    );
    final tasks = List.generate(
      5,
      (index) => _task(id: 'completed-$index', now: now, isCompleted: true),
    );
    final result = engine.generate(
      metrics: _metrics(now: now, focus: focus, activeTasks: tasks),
      activeTasks: tasks,
      categories: const [],
      reminders: const [],
      now: now,
    );

    expect(result.recommendations, hasLength(1));
    expect(
      result.recommendations.single.id,
      'focus.completed_category_concentration',
    );
    expect(
      result.recommendations.single.explanation,
      contains('not time spent'),
    );
  });

  test(
    'compares only fully covered equivalent periods and labels state changes',
    () {
      final selectedPeriod = _day(now.subtract(const Duration(days: 1)));
      final comparisonPeriod = selectedPeriod.shift(-1);
      final metrics = _metrics(
        now: now,
        selectedPeriod: selectedPeriod,
        selectedSnapshots: [
          _snapshot(
            capturedAt: selectedPeriod.startDate,
            totalTasks: 10,
            completedTasks: 7,
          ),
        ],
        comparisonSnapshots: [
          _snapshot(
            capturedAt: comparisonPeriod.startDate,
            totalTasks: 10,
            completedTasks: 4,
          ),
        ],
      );
      final result = engine.generate(
        metrics: metrics,
        activeTasks: List.generate(
          5,
          (index) => _task(
            id: 'pending-$index',
            now: now,
            dueDate: now.subtract(const Duration(days: 2)),
          ),
        ),
        categories: const [],
        reminders: const [],
        now: now,
      );

      expect(result.recommendations, hasLength(1));
      expect(result.recommendations.single.id, 'trends.task_state_change');
      expect(
        result.recommendations.single.explanation,
        contains('not task completion events'),
      );
      expect(
        result.recommendations.single.evidence.map((entry) => entry.label),
        containsAll(['Snapshot dates', 'Coverage']),
      );
      expect(
        result.recommendations.single.action,
        InsightRecommendationAction.none,
      );

      final incomplete = engine.generate(
        metrics: _metrics(
          now: now,
          selectedPeriod: selectedPeriod,
          selectedSnapshots: [
            _snapshot(
              capturedAt: selectedPeriod.startDate,
              totalTasks: 10,
              completedTasks: 7,
            ),
          ],
        ),
        activeTasks: const [],
        categories: const [],
        reminders: const [],
        now: now,
      );
      expect(incomplete.state, InsightsRecommendationState.insufficientData);
      expect(incomplete.recommendations, isEmpty);
    },
  );

  test('returns insufficient data when no eligible source is available', () {
    final result = engine.generate(
      metrics: _metrics(now: now),
      activeTasks: const [],
      categories: const [],
      reminders: const [],
      now: now,
    );

    expect(result.state, InsightsRecommendationState.insufficientData);
    expect(result.recommendations, isEmpty);
  });
}

AnalyticsPeriod _day(DateTime date) =>
    AnalyticsPeriod(type: AnalyticsPeriodType.day, anchor: date);

ProductivityMetrics _metrics({
  required DateTime now,
  Iterable<Task> activeTasks = const [],
  AnalyticsPeriod? selectedPeriod,
  FocusMetric? focus,
  List<InsightsSnapshot> selectedSnapshots = const [],
  List<InsightsSnapshot> comparisonSnapshots = const [],
}) {
  final period = selectedPeriod ?? _day(now);
  final comparisonPeriod = period.shift(-1);
  final selectedResult = InsightsPeriodResult(
    period: period,
    snapshots: selectedSnapshots,
  );
  final comparisonResult = InsightsPeriodResult(
    period: comparisonPeriod,
    snapshots: comparisonSnapshots,
  );
  final current = selectedResult.latestSnapshot;
  final previous = comparisonResult.latestSnapshot;
  final trendAvailable =
      current != null &&
      previous != null &&
      current.metricsSchemaVersion == previous.metricsSchemaVersion;
  final asOfPeriod = _day(now);
  final eligibleTasks = activeTasks
      .where((task) => !task.archived && task.deletedAt == null)
      .toList(growable: false);
  final completedTasks = eligibleTasks.where((task) => task.isCompleted).length;
  final pendingTasks = eligibleTasks.length - completedTasks;
  final todayKey = AnalyticsPeriod.dateKeyFor(now);
  final overdueTasks = eligibleTasks.where((task) {
    final dueDate = task.dueDate;
    return !task.isCompleted &&
        dueDate != null &&
        AnalyticsPeriod.dateKeyFor(dueDate).compareTo(todayKey) < 0;
  }).length;
  return ProductivityMetrics(
    selectedPeriod: period,
    completion: CompletionMetric(
      asOfPeriod: asOfPeriod,
      availability: eligibleTasks.isEmpty
          ? ProductivityMetricAvailability.unavailable
          : ProductivityMetricAvailability.available,
      explanation: 'Current task state',
      totalTasks: eligibleTasks.isEmpty ? null : eligibleTasks.length,
      completedTasks: eligibleTasks.isEmpty ? null : completedTasks,
      pendingTasks: eligibleTasks.isEmpty ? null : pendingTasks,
      overdueTasks: eligibleTasks.isEmpty ? null : overdueTasks,
      completionRate: eligibleTasks.isEmpty
          ? null
          : completedTasks / eligibleTasks.length,
    ),
    consistency: ConsistencyMetric(
      period: period,
      recordedSnapshotDays: selectedResult.availableSnapshotCount,
      expectedSnapshotDays: selectedResult.expectedSnapshotCount,
      explanation: 'Not available',
    ),
    streak: StreakMetric(
      period: period,
      recordedSnapshotDays: selectedResult.availableSnapshotCount,
      expectedSnapshotDays: selectedResult.expectedSnapshotCount,
      explanation: 'Not available',
    ),
    focus:
        focus ??
        FocusMetric(
          asOfPeriod: asOfPeriod,
          availability: ProductivityMetricAvailability.unavailable,
          explanation: 'Not available',
        ),
    trends: ProductivityTrendMetric(
      periodResult: selectedResult,
      comparisonPeriodResult: comparisonResult,
      availability: trendAvailable
          ? ProductivityMetricAvailability.available
          : ProductivityMetricAvailability.unavailable,
    ),
  );
}

Task _task({
  required String id,
  required DateTime now,
  DateTime? dueDate,
  bool isCompleted = false,
  Priority priority = Priority.medium,
  String? categoryId,
  RepeatType repeatType = RepeatType.none,
}) {
  return Task(
    id: id,
    title: id,
    createdAt: now,
    dueDate: dueDate,
    isCompleted: isCompleted,
    priority: priority,
    categoryId: categoryId,
    repeatType: repeatType,
  );
}

Reminder _reminder({
  required String id,
  required DateTime scheduledAt,
  required DateTime now,
  bool isActive = true,
  String? relatedItemId,
  bool archived = false,
  DateTime? deletedAt,
}) {
  return Reminder(
    id: id,
    title: id,
    scheduledAt: scheduledAt,
    relatedItemId: relatedItemId,
    type: ReminderType.task,
    isActive: isActive,
    createdAt: now,
    archived: archived,
    deletedAt: deletedAt,
  );
}

InsightsSnapshot _snapshot({
  required DateTime capturedAt,
  required int totalTasks,
  required int completedTasks,
}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(capturedAt);
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: capturedAt,
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: completedTasks,
    pendingTasks: totalTasks - completedTasks,
    completionRate: completedTasks / totalTasks,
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
