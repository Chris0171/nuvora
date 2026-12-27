import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class ProductivityMetricsSection extends ConsumerWidget {
  const ProductivityMetricsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final metrics = ref.watch(productivityMetricsProvider);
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
          Text(strings.insightsMetrics, style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.insightsMetricsIntro,
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          metrics.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: strings.insightsMetricsLoading,
                ),
              ),
            ),
            error: (error, stackTrace) => _MetricError(
              onRetry: () {
                ref
                  ..invalidate(productivityMetricsProvider)
                  ..invalidate(activeTasksProvider)
                  ..invalidate(categoriesProvider)
                  ..invalidate(insightsPeriodResultProvider);
              },
            ),
            data: (value) => _MetricsGrid(
              metrics: value,
              categories: ref.watch(categoriesProvider).valueOrNull ?? const [],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics, required this.categories});

  final ProductivityMetrics metrics;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final columns = AppResponsive.adaptiveColumns(
      context,
      mobile: 1,
      tablet: 2,
      desktop: 2,
    );
    final spacing = AppSpacing.md;
    final strings = AppLocalizations.of(context)!;
    final cards = [
      _CompletionCard(metric: metrics.completion),
      _UnavailableCard(
        title: strings.insightsConsistency,
        explanation: strings.insightsConsistencyExplanation,
        recordedDays: metrics.consistency.recordedSnapshotDays,
        expectedDays: metrics.consistency.expectedSnapshotDays,
      ),
      _UnavailableCard(
        title: strings.insightsStreak,
        explanation: strings.insightsStreakExplanation,
        recordedDays: metrics.streak.recordedSnapshotDays,
        expectedDays: metrics.streak.expectedSnapshotDays,
      ),
      _FocusCard(metric: metrics.focus, categories: categories),
      _TrendCard(metric: metrics.trends),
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.child});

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

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({required this.metric});

  final CompletionMetric metric;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _MetricCard(
      title: strings.insightsCompletionTitle,
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricValue(
                  label: strings.insightsCompletionRate,
                  value: '${(metric.completionRate! * 100).round()}%',
                ),
                _MetricValue(
                  label: strings.insightsCompletedTotal,
                  value:
                      '${insightsInteger(context, metric.completedTasks!)} / ${insightsInteger(context, metric.totalTasks!)}',
                ),
                _MetricValue(
                  label: strings.insightsPendingOverdue,
                  value:
                      '${insightsInteger(context, metric.pendingTasks!)} · ${insightsInteger(context, metric.overdueTasks!)}',
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.insightsCompletionExplanation,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : _UnavailableMessage(explanation: strings.insightsCompletionEmpty),
    );
  }
}

class _UnavailableCard extends StatelessWidget {
  const _UnavailableCard({
    required this.title,
    required this.explanation,
    required this.recordedDays,
    required this.expectedDays,
  });

  final String title;
  final String explanation;
  final int recordedDays;
  final int expectedDays;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _MetricCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.insightsNotAvailable, style: AppTypography.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          _UnavailableMessage(explanation: explanation),
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.insightsRecordedCoverage(recordedDays, expectedDays),
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.metric, required this.categories});

  final FocusMetric metric;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _MetricCard(
      title: strings.insightsFocusTitle,
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.insightsCompletedActiveCount(
                    metric.completedTaskCount!,
                  ),
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.insightsByCategory,
                  style: AppTypography.labelMedium,
                ),
                ...metric.categories.map(
                  (entry) => _MetricValue(
                    label: insightsCategoryLabel(strings, entry, categories),
                    value:
                        '${insightsInteger(context, entry.taskCount)} · ${(entry.share * 100).round()}%',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.insightsByPriority,
                  style: AppTypography.labelMedium,
                ),
                ...metric.priorities.map(
                  (entry) => _MetricValue(
                    label: insightsPriorityLabel(strings, entry.priority),
                    value:
                        '${insightsInteger(context, entry.taskCount)} · ${(entry.share * 100).round()}%',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.insightsFocusExplanation,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : _UnavailableMessage(explanation: strings.insightsFocusEmpty),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.metric});

  final ProductivityTrendMetric metric;

  @override
  Widget build(BuildContext context) {
    final current = metric.periodResult;
    final comparison = metric.comparisonPeriodResult;
    final currentSnapshot = current.latestSnapshot;
    final comparisonSnapshot = comparison.latestSnapshot;
    final strings = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();

    return _MetricCard(
      title: strings.insightsTrendsTitle(
        _periodName(strings, current.period.type),
      ),
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricValue(
                  label: strings.insightsTaskTotalsComparison,
                  value:
                      '${insightsInteger(context, currentSnapshot!.totalTasks)} · '
                      '${insightsInteger(context, comparisonSnapshot!.totalTasks)}',
                ),
                _MetricValue(
                  label: strings.insightsCompletedStateChange,
                  value:
                      '${_signedInt(metric.completedTaskStateChange!, locale)} '
                      '(${_signedPercent(metric.completedTaskRelativeChangePercent, locale, strings)})',
                ),
                _MetricValue(
                  label: strings.insightsRateChange,
                  value: metric.completionRateChangePercentagePoints == null
                      ? strings.insightsEmptySnapshotRate
                      : '${strings.insightsPercentagePoints(_signedNumber(metric.completionRateChangePercentagePoints!, locale))} '
                            '(${_signedPercent(metric.completionRateRelativeChangePercent, locale, strings)})',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.insightsLatestSnapshots(
                    insightsDate(context, currentSnapshot.periodDate),
                    insightsDate(context, comparisonSnapshot.periodDate),
                  ),
                  style: AppTypography.bodySmall,
                ),
                Text(
                  strings.insightsComparisonCoverage(
                    '${current.availableSnapshotCount}/${current.expectedSnapshotCount}',
                    '${comparison.availableSnapshotCount}/${comparison.expectedSnapshotCount}',
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.insightsTrendDisclaimer,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _UnavailableMessage(
                  explanation: insightsTrendUnavailable(strings, metric),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.insightsComparisonCoverage(
                    '${current.availableSnapshotCount}/${current.expectedSnapshotCount}',
                    '${comparison.availableSnapshotCount}/${comparison.expectedSnapshotCount}',
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableMessage extends StatelessWidget {
  const _UnavailableMessage({required this.explanation});

  final String explanation;

  @override
  Widget build(BuildContext context) {
    return Text(
      explanation,
      style: AppTypography.bodySmall.copyWith(color: context.appTextSecondary),
    );
  }
}

class _MetricError extends StatelessWidget {
  const _MetricError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            AppLocalizations.of(context)!.insightsMetricsError,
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
    AnalyticsPeriodType.day => strings.insightsDaily,
    AnalyticsPeriodType.week => strings.insightsWeekly,
    AnalyticsPeriodType.month => strings.insightsMonthly,
    AnalyticsPeriodType.year => strings.insightsYearly,
  };
}

String _signedInt(int value, String locale) {
  final formatted = NumberFormat.decimalPattern(locale).format(value);
  return value > 0 ? '+$formatted' : formatted;
}

String _signedNumber(double value, String locale) {
  final formatted = NumberFormat('0.0', locale).format(value);
  return value > 0 ? '+$formatted' : formatted;
}

String _signedPercent(double? value, String locale, AppLocalizations strings) {
  if (value == null) return strings.insightsShortUnavailable;
  return '${_signedNumber(value, locale)}%';
}

String insightsDate(BuildContext context, String date) => DateFormat.yMMMd(
  Localizations.localeOf(context).toString(),
).format(DateTime.parse(date));

String insightsInteger(BuildContext context, int value) =>
    NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    ).format(value);

String insightsCategoryLabel(
  AppLocalizations strings,
  FocusCategoryDistribution entry,
  List<Category> categories,
) {
  if (entry.categoryId == null) return strings.insightsUncategorized;
  if (!categories.any((category) => category.id == entry.categoryId)) {
    return strings.insightsUnknownCategory;
  }
  return entry.label;
}

String insightsPriorityLabel(AppLocalizations strings, Priority priority) =>
    switch (priority) {
      Priority.low => strings.priorityLow,
      Priority.medium => strings.priorityMedium,
      Priority.high => strings.priorityHigh,
      Priority.urgent => strings.priorityUrgent,
    };

String insightsTrendUnavailable(
  AppLocalizations strings,
  ProductivityTrendMetric metric,
) {
  if (metric.periodResult.latestSnapshot == null ||
      metric.comparisonPeriodResult.latestSnapshot == null) {
    return strings.insightsTrendMissingSnapshot;
  }
  if (metric.periodResult.latestSnapshot!.metricsSchemaVersion !=
      metric.comparisonPeriodResult.latestSnapshot!.metricsSchemaVersion) {
    return strings.insightsTrendSchemaMismatch;
  }
  return strings.insightsTrendUnavailable;
}
