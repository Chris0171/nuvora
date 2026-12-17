import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/insights/domain/services/productivity_metrics_calculator.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

final productivityMetricsProvider = FutureProvider<ProductivityMetrics>((
  ref,
) async {
  final selectedPeriod = ref.watch(selectedInsightsPeriodProvider);
  final selectedResultFuture = ref.watch(insightsPeriodResultProvider.future);
  final tasksFuture = ref.watch(activeTasksProvider.future);
  final categoriesFuture = ref.watch(categoriesProvider.future);

  final comparisonPeriod = selectedPeriod.shift(-1);
  final repository = ref.read(insightsSnapshotRepositoryProvider);
  final comparisonResultFuture = repository
      .getHistory(
        fromPeriodDate: comparisonPeriod.startDateKey,
        toPeriodDate: comparisonPeriod.endDateKey,
      )
      .then(
        (snapshots) => InsightsPeriodResult(
          period: comparisonPeriod,
          snapshots: snapshots,
        ),
      );

  final selectedResult = await selectedResultFuture;
  final comparisonResult = await comparisonResultFuture;
  final tasks = await tasksFuture;
  final categories = await categoriesFuture;

  return const ProductivityMetricsCalculator().calculate(
    activeTasks: tasks,
    categories: categories,
    now: DateTime.now(),
    selectedPeriod: selectedPeriod,
    selectedPeriodResult: selectedResult,
    comparisonPeriodResult: comparisonResult,
  );
});
