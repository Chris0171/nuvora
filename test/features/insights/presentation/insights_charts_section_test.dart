import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/insights/application/controllers/insights_charts_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/models/insights_chart_data.dart';
import 'package:nuvora/features/insights/domain/services/productivity_metrics_calculator.dart';
import 'package:nuvora/features/insights/presentation/widgets/insights_charts_section.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('localizes dates, tooltips and category names in Spanish', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final data = _chartData(
      now: DateTime(2025, 5, 7, 12),
      activeTasks: [_task('one', categoryId: 'work', isCompleted: true)],
      categories: const [Category(id: 'work', name: 'Work')],
      selectedSnapshots: [
        _snapshot(DateTime(2025, 5, 5), totalTasks: 4, completedTasks: 2),
      ],
      comparisonSnapshots: const [],
    );
    await tester.pumpWidget(_app(data, locale: const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('Gráficos de análisis'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(
      find.byTooltip(
        '5 may 2025: 2 completadas, 2 pendientes, 4 en total; tasa de finalización del 50%',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Work: 1 tarea completada, 100%'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('keeps the chart layout while data is loading', (tester) async {
    final completer = Completer<InsightsChartData>();
    await tester.pumpWidget(_appFrom(() => completer.future));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      _chartData(
        now: DateTime(2025, 5, 7, 12),
        selectedSnapshots: const [],
        comparisonSnapshots: const [],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Insights charts'), findsOneWidget);
  });

  testWidgets('shows a retryable chart data error', (tester) async {
    await tester.pumpWidget(
      _appFrom(() async => throw StateError('unavailable')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load chart data.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('charts show recorded snapshots, focus shares and availability', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    final data = _chartData(
      now: DateTime(2025, 5, 7, 12),
      activeTasks: [
        _task('one', categoryId: 'work', isCompleted: true),
        _task('two', categoryId: 'work', isCompleted: true),
      ],
      categories: const [Category(id: 'work', name: 'Work')],
      selectedSnapshots: [
        _snapshot(DateTime(2025, 5, 5), totalTasks: 4, completedTasks: 2),
        _snapshot(DateTime(2025, 5, 7), totalTasks: 0, completedTasks: 0),
      ],
      comparisonSnapshots: [
        _snapshot(DateTime(2025, 4, 28), totalTasks: 2, completedTasks: 1),
      ],
    );

    await tester.pumpWidget(_app(data));
    await tester.pumpAndSettle();

    expect(find.text('Recorded completion state · week'), findsOneWidget);
    expect(find.text('May 5, 2025'), findsWidgets);
    expect(find.text('May 7, 2025'), findsWidgets);
    expect(find.text('May 6, 2025'), findsNothing);
    expect(
      find.byTooltip(
        'May 5, 2025: 2 completed, 2 pending, 4 total; 50% completion rate',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'May 5, 2025: 2 completed, 2 pending, 4 total; 50% completion rate',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Focus distribution · current completed tasks'),
      findsOneWidget,
    );
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Consistency and streaks'), findsOneWidget);
    expect(find.text('Consistency · not charted'), findsOneWidget);
    expect(find.text('Streaks · not charted'), findsOneWidget);
    semanticsHandle.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty and denominator-free histories do not draw zero bars', (
    tester,
  ) async {
    final data = _chartData(
      now: DateTime(2025, 5, 7, 12),
      selectedSnapshots: [
        _snapshot(DateTime(2025, 5, 7), totalTasks: 0, completedTasks: 0),
      ],
      comparisonSnapshots: [
        _snapshot(DateTime(2025, 5, 6), totalTasks: 1, completedTasks: 0),
      ],
    );

    await tester.pumpWidget(_app(data));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('completion percentages cannot be charted'),
      findsOneWidget,
    );
    expect(find.textContaining('no task denominator'), findsNothing);
    expect(find.text('0%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('periods without snapshots show an explicit empty state', (
    tester,
  ) async {
    final data = _chartData(
      now: DateTime(2025, 5, 7, 12),
      selectedSnapshots: const [],
      comparisonSnapshots: const [],
    );

    await tester.pumpWidget(_app(data));
    await tester.pumpAndSettle();

    expect(find.text('No snapshots recorded for this period.'), findsOneWidget);
    expect(find.textContaining('A snapshot is required'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('charts adapt to light/dark themes and narrow/wide layouts', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final data = _chartData(
      now: DateTime(2025, 5, 7, 12),
      activeTasks: [
        _task('one', categoryId: 'work', isCompleted: true),
        _task('two', categoryId: 'home', isCompleted: true),
      ],
      categories: const [
        Category(id: 'work', name: 'Work'),
        Category(id: 'home', name: 'Home'),
      ],
      selectedSnapshots: [
        _snapshot(DateTime(2025, 5, 5), totalTasks: 4, completedTasks: 2),
      ],
      comparisonSnapshots: [
        _snapshot(DateTime(2025, 4, 28), totalTasks: 2, completedTasks: 1),
      ],
    );

    for (final (size, theme) in [
      (const Size(320, 568), AppTheme.light()),
      (const Size(1280, 900), AppTheme.dark()),
    ]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(_app(data, theme: theme));
      await tester.pumpAndSettle();

      expect(find.text('Insights charts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}

Widget _app(InsightsChartData data, {ThemeData? theme, Locale? locale}) {
  return _appFrom(() async => data, theme: theme, locale: locale);
}

Widget _appFrom(
  Future<InsightsChartData> Function() loadData, {
  ThemeData? theme,
  Locale? locale,
}) {
  return ProviderScope(
    overrides: [
      insightsChartsDataProvider.overrideWith((ref) => loadData()),
      categoriesProvider.overrideWith(
        (ref) async => const [
          Category(id: 'work', name: 'Work'),
          Category(id: 'home', name: 'Home'),
        ],
      ),
    ],
    child: MaterialApp(
      locale: locale ?? const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme ?? AppTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: const InsightsChartsSection(),
        ),
      ),
    ),
  );
}

InsightsChartData _chartData({
  required DateTime now,
  List<Task> activeTasks = const [],
  List<Category> categories = const [],
  required List<InsightsSnapshot> selectedSnapshots,
  required List<InsightsSnapshot> comparisonSnapshots,
}) {
  final selectedPeriod = AnalyticsPeriod(
    type: AnalyticsPeriodType.week,
    anchor: now,
  );
  final metrics = const ProductivityMetricsCalculator().calculate(
    activeTasks: activeTasks,
    categories: categories,
    now: now,
    selectedPeriod: selectedPeriod,
    selectedPeriodResult: InsightsPeriodResult(
      period: selectedPeriod,
      snapshots: selectedSnapshots,
    ),
    comparisonPeriodResult: InsightsPeriodResult(
      period: selectedPeriod.shift(-1),
      snapshots: comparisonSnapshots,
    ),
  );
  return InsightsChartData.fromMetrics(metrics);
}

Task _task(String id, {String? categoryId, bool isCompleted = false}) {
  return Task(
    id: id,
    title: id,
    createdAt: DateTime(2025, 5, 1),
    isCompleted: isCompleted,
    priority: Priority.medium,
    categoryId: categoryId,
    repeatType: RepeatType.none,
  );
}

InsightsSnapshot _snapshot(
  DateTime date, {
  required int totalTasks,
  required int completedTasks,
}) {
  final periodDate = AnalyticsPeriod.dateKeyFor(date);
  return InsightsSnapshot(
    id: periodDate,
    periodDate: periodDate,
    capturedAt: date,
    metricsSchemaVersion: 1,
    totalTasks: totalTasks,
    completedTasks: completedTasks,
    pendingTasks: totalTasks - completedTasks,
    completionRate: totalTasks == 0 ? 0 : completedTasks / totalTasks,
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
