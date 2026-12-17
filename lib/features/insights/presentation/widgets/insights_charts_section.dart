import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/insights/application/controllers/insights_charts_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/models/insights_chart_data.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

class InsightsChartsSection extends ConsumerWidget {
  const InsightsChartsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final chartsAsync = ref.watch(insightsChartsDataProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Insights charts', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Charts use recorded snapshots and current task distributions. '
            'Missing snapshots are omitted, not treated as zero activity.',
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          chartsAsync.when(
            loading: () => const SizedBox(
              height: 140,
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading Insights charts',
                ),
              ),
            ),
            error: (error, stackTrace) => _ChartsError(
              onRetry: () {
                ref
                  ..invalidate(insightsChartsDataProvider)
                  ..invalidate(productivityMetricsProvider)
                  ..invalidate(insightsPeriodResultProvider)
                  ..invalidate(activeTasksProvider)
                  ..invalidate(categoriesProvider);
              },
            ),
            data: (data) => AnimatedSwitcher(
              duration: AppMotion.resolvedDuration(
                context,
                AppMotion.shortDuration,
              ),
              child: _ChartsGrid(
                key: ValueKey(
                  '${data.period.type.name}:${data.period.startDateKey}:'
                  '${data.availableSnapshotCount}',
                ),
                data: data,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartsGrid extends StatelessWidget {
  const _ChartsGrid({super.key, required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    final columns = AppResponsive.adaptiveColumns(
      context,
      mobile: 1,
      tablet: 2,
      desktop: 2,
    );
    const spacing = AppSpacing.md;
    final cards = [
      _CompletionHistoryChart(data: data),
      _FocusDistributionChart(data: data),
      _TrendComparisonChart(data: data),
      _UnavailableHistoryCard(data: data),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: width, child: card))
              .toList(growable: false),
        );
      },
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appSurfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _CompletionHistoryChart extends StatelessWidget {
  const _CompletionHistoryChart({required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    final points = data.completionPoints;
    final period = data.period;
    final pointsWithRate = points.where(
      (point) => point.completionRate != null,
    );

    return _ChartCard(
      title: 'Recorded completion state · ${_periodName(period.type)}',
      child: points.isEmpty
          ? const _ChartEmptyState(
              message: 'No snapshots recorded for this period.',
            )
          : pointsWithRate.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CoverageText(data: data),
                const SizedBox(height: AppSpacing.sm),
                const _ChartEmptyState(
                  message:
                      'Snapshots contain no tasks; completion percentages '
                      'cannot be charted.',
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CoverageText(data: data),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Completion rate · 0–100%',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: points.length > 4 ? 300 : points.length * 76,
                  child: ListView.separated(
                    itemCount: points.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) =>
                        _CompletionSnapshotBar(point: points[index]),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Each bar is a saved task state, not tasks completed on that '
                  'date. Snapshot task totals include archived tasks; days '
                  'without a snapshot are omitted.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _CompletionSnapshotBar extends StatelessWidget {
  const _CompletionSnapshotBar({required this.point});

  final CompletionSnapshotPoint point;

  @override
  Widget build(BuildContext context) {
    final rate = point.completionRate;
    final percent = rate == null ? null : (rate * 100).round();
    final details =
        '${point.periodDate}: ${point.completedTasks} completed, '
        '${point.pendingTasks} pending, ${point.totalTasks} total'
        '${percent == null ? '; rate unavailable' : '; $percent% completion rate'}';

    return Tooltip(
      message: details,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: details,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      point.periodDate,
                      style: AppTypography.bodySmall,
                    ),
                  ),
                  Text(
                    percent == null ? 'Rate n/a' : '$percent%',
                    style: AppTypography.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (rate == null)
                Text(
                  'No task denominator; rate not charted.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                )
              else
                LinearProgressIndicator(
                  value: rate,
                  minHeight: 8,
                  backgroundColor: context.appBorder,
                  valueColor: AlwaysStoppedAnimation(context.appPrimary),
                ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Completed ${point.completedTasks} · Pending '
                '${point.pendingTasks} · Total ${point.totalTasks}',
                style: AppTypography.bodySmall.copyWith(
                  color: context.appTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusDistributionChart extends StatelessWidget {
  const _FocusDistributionChart({required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    final focus = data.focus;
    return _ChartCard(
      title: 'Focus distribution · current completed tasks',
      child: !focus.isAvailable
          ? _ChartEmptyState(message: focus.explanation)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${focus.completedTaskCount} completed active tasks',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('By category', style: AppTypography.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                ...focus.categories.map(
                  (entry) => _DistributionBar(
                    label: entry.label,
                    count: entry.taskCount,
                    share: entry.share,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('By priority', style: AppTypography.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                ...focus.priorities.map(
                  (entry) => _DistributionBar(
                    label: entry.priority.name,
                    count: entry.taskCount,
                    share: entry.share,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Bars show task share, not time spent. Historical category '
                  'and priority data are not stored.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.label,
    required this.count,
    required this.share,
  });

  final String label;
  final int count;
  final double share;

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).round();
    final details = '$label: $count completed tasks, $percent%';
    return Tooltip(
      message: details,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: details,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(label, style: AppTypography.bodySmall)),
                  Text('$count · $percent%', style: AppTypography.labelMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              LinearProgressIndicator(
                value: share,
                minHeight: 8,
                backgroundColor: context.appBorder,
                valueColor: AlwaysStoppedAnimation(context.appPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrendComparisonChart extends StatelessWidget {
  const _TrendComparisonChart({required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    final trends = data.trends;
    final current = trends.periodResult.latestSnapshot;
    final previous = trends.comparisonPeriodResult.latestSnapshot;

    return _ChartCard(
      title: 'Recorded completion-rate comparison',
      child: !trends.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ChartEmptyState(
                  message:
                      trends.unavailableReason ??
                      'There is not enough data to compare these periods.',
                ),
                const SizedBox(height: AppSpacing.sm),
                _CoverageText(data: data),
                Text(
                  'Previous period snapshots: '
                  '${trends.comparisonPeriodResult.availableSnapshotCount}/'
                  '${trends.comparisonPeriodResult.expectedSnapshotCount}.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : current!.totalTasks == 0 || previous!.totalTasks == 0
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _ChartEmptyState(
                  message:
                      'Completion-rate comparison is unavailable because at '
                      'least one snapshot has no task denominator.',
                ),
                _CoverageText(data: data),
                Text(
                  'Previous period snapshots: '
                  '${trends.comparisonPeriodResult.availableSnapshotCount}/'
                  '${trends.comparisonPeriodResult.expectedSnapshotCount}.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Same 0–100% scale · latest snapshot in each period',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _TrendRateBar(
                  label: 'Selected · ${trends.periodResult.period.type.name}',
                  date: current.periodDate,
                  completed: current.completedTasks,
                  total: current.totalTasks,
                  rate: current.completionRate,
                ),
                const SizedBox(height: AppSpacing.md),
                _TrendRateBar(
                  label:
                      'Previous · ${trends.comparisonPeriodResult.period.type.name}',
                  date: previous.periodDate,
                  completed: previous.completedTasks,
                  total: previous.totalTasks,
                  rate: previous.completionRate,
                ),
                const SizedBox(height: AppSpacing.sm),
                _CoverageText(data: data),
                Text(
                  'Previous period snapshots: '
                  '${trends.comparisonPeriodResult.availableSnapshotCount}/'
                  '${trends.comparisonPeriodResult.expectedSnapshotCount}.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'This compares recorded task states, not completions during '
                  'either period. Snapshot task totals include archived tasks.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _TrendRateBar extends StatelessWidget {
  const _TrendRateBar({
    required this.label,
    required this.date,
    required this.completed,
    required this.total,
    required this.rate,
  });

  final String label;
  final String date;
  final int completed;
  final int total;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final percent = (rate * 100).round();
    final details =
        '$label, latest snapshot $date: $completed of $total tasks, $percent%';
    return Tooltip(
      message: details,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: details,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('$label · $date')),
                Text('$completed/$total · $percent%'),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(
              value: rate,
              minHeight: 10,
              backgroundColor: context.appBorder,
              valueColor: AlwaysStoppedAnimation(context.appPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnavailableHistoryCard extends StatelessWidget {
  const _UnavailableHistoryCard({required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      title: 'Consistency and streaks',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _UnavailableMetric(
            title: 'Consistency',
            explanation: data.consistency.explanation,
          ),
          const SizedBox(height: AppSpacing.md),
          _UnavailableMetric(
            title: 'Streaks',
            explanation: data.streak.explanation,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Selected-period snapshots: '
            '${data.consistency.recordedSnapshotDays}/'
            '${data.consistency.expectedSnapshotDays}. Coverage does not '
            'confirm activity.',
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No activity chart is drawn until reliable completion dates are '
            'recorded.',
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableMetric extends StatelessWidget {
  const _UnavailableMetric({required this.title, required this.explanation});

  final String title;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$title · not charted', style: AppTypography.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          explanation,
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
      ],
    );
  }
}

class _CoverageText extends StatelessWidget {
  const _CoverageText({required this.data});

  final InsightsChartData data;

  @override
  Widget build(BuildContext context) {
    final period = data.period;
    return Text(
      '${period.startDateKey} – ${period.endDateKey} · '
      '${data.availableSnapshotCount}/${data.expectedSnapshotCount} '
      'snapshots.',
      style: AppTypography.bodySmall.copyWith(color: context.appTextSecondary),
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: context.appTextSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartsError extends StatelessWidget {
  const _ChartsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Could not load chart data.',
            style: AppTypography.bodyMedium.copyWith(color: context.appError),
          ),
        ),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    );
  }
}

String _periodName(AnalyticsPeriodType type) {
  return switch (type) {
    AnalyticsPeriodType.day => 'day',
    AnalyticsPeriodType.week => 'week',
    AnalyticsPeriodType.month => 'month',
    AnalyticsPeriodType.year => 'year',
  };
}
