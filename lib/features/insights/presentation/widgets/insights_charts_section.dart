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
import 'package:nuvora/features/insights/presentation/widgets/productivity_metrics_section.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class InsightsChartsSection extends ConsumerWidget {
  const InsightsChartsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final chartsAsync = ref.watch(insightsChartsDataProvider);
    final strings = AppLocalizations.of(context)!;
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
          Text(strings.insightsCharts, style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.insightsChartsIntro,
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          chartsAsync.when(
            loading: () => SizedBox(
              height: 140,
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: strings.insightsChartsLoading,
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
                categories:
                    ref.watch(categoriesProvider).valueOrNull ?? const [],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartsGrid extends StatelessWidget {
  const _ChartsGrid({super.key, required this.data, required this.categories});

  final InsightsChartData data;
  final List<Category> categories;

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
      _FocusDistributionChart(data: data, categories: categories),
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
    final strings = AppLocalizations.of(context)!;
    final pointsWithRate = points.where(
      (point) => point.completionRate != null,
    );

    return _ChartCard(
      title: strings.insightsChartCompletionTitle(
        _periodName(strings, period.type),
      ),
      child: points.isEmpty
          ? _ChartEmptyState(message: strings.insightsChartNoSnapshots)
          : pointsWithRate.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CoverageText(data: data),
                const SizedBox(height: AppSpacing.sm),
                _ChartEmptyState(message: strings.insightsChartNoTasks),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CoverageText(data: data),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.insightsChartRateScale,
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
                  strings.insightsChartSnapshotDisclaimer,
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
    final strings = AppLocalizations.of(context)!;
    final date = insightsDate(context, point.periodDate);
    final details = strings.insightsChartSnapshotDetails(
      date,
      point.completedTasks,
      point.pendingTasks,
      point.totalTasks,
      percent == null
          ? strings.insightsChartRateUnavailable
          : strings.insightsChartRateValue(percent),
    );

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
                  Expanded(child: Text(date, style: AppTypography.bodySmall)),
                  Text(
                    percent == null
                        ? strings.insightsChartRateShort
                        : '$percent%',
                    style: AppTypography.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (rate == null)
                Text(
                  strings.insightsChartNoDenominator,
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
                strings.insightsChartTaskCounts(
                  point.completedTasks,
                  point.pendingTasks,
                  point.totalTasks,
                ),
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
  const _FocusDistributionChart({required this.data, required this.categories});

  final InsightsChartData data;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final focus = data.focus;
    final strings = AppLocalizations.of(context)!;
    return _ChartCard(
      title: strings.insightsChartFocus,
      child: !focus.isAvailable
          ? _ChartEmptyState(message: strings.insightsFocusEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.insightsCompletedActiveCount(
                    focus.completedTaskCount!,
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.insightsByCategory,
                  style: AppTypography.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                ...focus.categories.map(
                  (entry) => _DistributionBar(
                    label: insightsCategoryLabel(strings, entry, categories),
                    count: entry.taskCount,
                    share: entry.share,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.insightsByPriority,
                  style: AppTypography.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                ...focus.priorities.map(
                  (entry) => _DistributionBar(
                    label: insightsPriorityLabel(strings, entry.priority),
                    count: entry.taskCount,
                    share: entry.share,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.insightsChartFocusDisclaimer,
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
    final details = AppLocalizations.of(
      context,
    )!.insightsChartDistributionDetails(label, count, percent);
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
                  Text(
                    '${insightsInteger(context, count)} · $percent%',
                    style: AppTypography.labelMedium,
                  ),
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
    final strings = AppLocalizations.of(context)!;

    return _ChartCard(
      title: strings.insightsChartComparison,
      child: !trends.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ChartEmptyState(
                  message: insightsTrendUnavailable(strings, trends),
                ),
                const SizedBox(height: AppSpacing.sm),
                _CoverageText(data: data),
                Text(
                  strings.insightsChartPreviousCoverage(
                    trends.comparisonPeriodResult.availableSnapshotCount,
                    trends.comparisonPeriodResult.expectedSnapshotCount,
                  ),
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
                _ChartEmptyState(message: strings.insightsChartEmptyComparison),
                _CoverageText(data: data),
                Text(
                  strings.insightsChartPreviousCoverage(
                    trends.comparisonPeriodResult.availableSnapshotCount,
                    trends.comparisonPeriodResult.expectedSnapshotCount,
                  ),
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
                  strings.insightsChartComparisonScale,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _TrendRateBar(
                  label: strings.insightsChartSelectedPeriod(
                    _periodName(strings, trends.periodResult.period.type),
                  ),
                  date: current.periodDate,
                  completed: current.completedTasks,
                  total: current.totalTasks,
                  rate: current.completionRate,
                ),
                const SizedBox(height: AppSpacing.md),
                _TrendRateBar(
                  label: strings.insightsChartPreviousPeriod(
                    _periodName(
                      strings,
                      trends.comparisonPeriodResult.period.type,
                    ),
                  ),
                  date: previous.periodDate,
                  completed: previous.completedTasks,
                  total: previous.totalTasks,
                  rate: previous.completionRate,
                ),
                const SizedBox(height: AppSpacing.sm),
                _CoverageText(data: data),
                Text(
                  strings.insightsChartPreviousCoverage(
                    trends.comparisonPeriodResult.availableSnapshotCount,
                    trends.comparisonPeriodResult.expectedSnapshotCount,
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.insightsChartComparisonDisclaimer,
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
    final formattedDate = insightsDate(context, date);
    final details = AppLocalizations.of(context)!.insightsChartTrendDetails(
      label,
      formattedDate,
      completed,
      total,
      percent,
    );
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
                Expanded(child: Text('$label · $formattedDate')),
                Text(
                  '${insightsInteger(context, completed)}/${insightsInteger(context, total)} · $percent%',
                ),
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
    final strings = AppLocalizations.of(context)!;
    return _ChartCard(
      title: strings.insightsChartConsistencyStreaks,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _UnavailableMetric(
            title: strings.insightsConsistency,
            explanation: strings.insightsConsistencyExplanation,
          ),
          const SizedBox(height: AppSpacing.md),
          _UnavailableMetric(
            title: strings.insightsStreaks,
            explanation: strings.insightsStreakExplanation,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.insightsChartSelectedCoverage(
              data.consistency.recordedSnapshotDays,
              data.consistency.expectedSnapshotDays,
            ),
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.insightsChartNoActivity,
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
        Text(
          AppLocalizations.of(context)!.insightsChartNotCharted(title),
          style: AppTypography.labelMedium,
        ),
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
      AppLocalizations.of(context)!.insightsChartCoverage(
        insightsDate(context, period.startDateKey),
        insightsDate(context, period.endDateKey),
        data.availableSnapshotCount,
        data.expectedSnapshotCount,
      ),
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
            AppLocalizations.of(context)!.insightsChartsError,
            style: AppTypography.bodyMedium.copyWith(color: context.appError),
          ),
        ),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(AppLocalizations.of(context)!.retry),
        ),
      ],
    );
  }
}

String _periodName(AppLocalizations strings, AnalyticsPeriodType type) {
  return switch (type) {
    AnalyticsPeriodType.day => strings.calendarDay.toLowerCase(),
    AnalyticsPeriodType.week => strings.calendarWeek.toLowerCase(),
    AnalyticsPeriodType.month => strings.calendarMonth.toLowerCase(),
    AnalyticsPeriodType.year => strings.insightsYear.toLowerCase(),
  };
}
