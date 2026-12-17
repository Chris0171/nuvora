import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/domain/models/insights_chart_data.dart';

final insightsChartsDataProvider = FutureProvider<InsightsChartData>((
  ref,
) async {
  final metrics = await ref.watch(productivityMetricsProvider.future);
  return InsightsChartData.fromMetrics(metrics);
});
