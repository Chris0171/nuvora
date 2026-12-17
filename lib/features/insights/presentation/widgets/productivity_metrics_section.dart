import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/domain/models/productivity_metrics.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';

class ProductivityMetricsSection extends ConsumerWidget {
  const ProductivityMetricsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final metrics = ref.watch(productivityMetricsProvider);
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
          Text('Productivity metrics', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Current task metrics use active tasks. Trends compare saved '
            'states, not activity events. Notes and reminders are not treated '
            'as proof of completed work.',
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          metrics.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading productivity metrics',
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
            data: (value) => _MetricsGrid(metrics: value),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics});

  final ProductivityMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final columns = AppResponsive.adaptiveColumns(
      context,
      mobile: 1,
      tablet: 2,
      desktop: 2,
    );
    final spacing = AppSpacing.md;
    final cards = [
      _CompletionCard(metric: metrics.completion),
      _UnavailableCard(
        title: 'Consistency',
        explanation: metrics.consistency.explanation,
        recordedDays: metrics.consistency.recordedSnapshotDays,
        expectedDays: metrics.consistency.expectedSnapshotDays,
      ),
      _UnavailableCard(
        title: 'Streak',
        explanation: metrics.streak.explanation,
        recordedDays: metrics.streak.recordedSnapshotDays,
        expectedDays: metrics.streak.expectedSnapshotDays,
      ),
      _FocusCard(metric: metrics.focus),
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
    return _MetricCard(
      title: 'Completion · current active tasks',
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricValue(
                  label: 'Completion rate',
                  value: '${(metric.completionRate! * 100).round()}%',
                ),
                _MetricValue(
                  label: 'Completed / total',
                  value: '${metric.completedTasks} / ${metric.totalTasks}',
                ),
                _MetricValue(
                  label: 'Pending · overdue',
                  value: '${metric.pendingTasks} · ${metric.overdueTasks}',
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  metric.explanation,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : _UnavailableMessage(explanation: metric.explanation),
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
    return _MetricCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Not available', style: AppTypography.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          _UnavailableMessage(explanation: explanation),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Snapshots recorded: $recordedDays of $expectedDays days. '
            'This is coverage, not activity.',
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
  const _FocusCard({required this.metric});

  final FocusMetric metric;

  @override
  Widget build(BuildContext context) {
    return _MetricCard(
      title: 'Focus · current distribution',
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${metric.completedTaskCount} completed active tasks',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('By category', style: AppTypography.labelMedium),
                ...metric.categories.map(
                  (entry) => _MetricValue(
                    label: entry.label,
                    value:
                        '${entry.taskCount} · ${(entry.share * 100).round()}%',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('By priority', style: AppTypography.labelMedium),
                ...metric.priorities.map(
                  (entry) => _MetricValue(
                    label: entry.priority.name,
                    value:
                        '${entry.taskCount} · ${(entry.share * 100).round()}%',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  metric.explanation,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            )
          : _UnavailableMessage(explanation: metric.explanation),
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

    return _MetricCard(
      title: 'Trends · ${_periodName(current.period.type)}',
      child: metric.isAvailable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricValue(
                  label: 'Task totals (current · previous)',
                  value:
                      '${currentSnapshot!.totalTasks} · '
                      '${comparisonSnapshot!.totalTasks}',
                ),
                _MetricValue(
                  label: 'Completed-task state change',
                  value:
                      '${_signedInt(metric.completedTaskStateChange!)} '
                      '(${_signedPercent(metric.completedTaskRelativeChangePercent)})',
                ),
                _MetricValue(
                  label: 'Completion-rate change',
                  value: metric.completionRateChangePercentagePoints == null
                      ? 'n/a (empty task snapshot)'
                      : '${_signedNumber(metric.completionRateChangePercentagePoints!)} pp '
                            '(${_signedPercent(metric.completionRateRelativeChangePercent)})',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Latest snapshots: ${currentSnapshot.periodDate} vs '
                  '${comparisonSnapshot.periodDate}.',
                  style: AppTypography.bodySmall,
                ),
                Text(
                  'Coverage: ${current.availableSnapshotCount}/'
                  '${current.expectedSnapshotCount} vs '
                  '${comparison.availableSnapshotCount}/'
                  '${comparison.expectedSnapshotCount} days.',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'State differences are not completion events. Historical '
                  'task snapshots include archived tasks; relative change is '
                  'unavailable when the previous value is zero. Notes and '
                  'reminders are not treated as completed work.',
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
                  explanation:
                      metric.unavailableReason ??
                      'A safe comparison is not available.',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Coverage: ${current.availableSnapshotCount}/'
                  '${current.expectedSnapshotCount} vs '
                  '${comparison.availableSnapshotCount}/'
                  '${comparison.expectedSnapshotCount} days.',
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
            'Could not load productivity metrics.',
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
    AnalyticsPeriodType.day => 'daily',
    AnalyticsPeriodType.week => 'weekly',
    AnalyticsPeriodType.month => 'monthly',
    AnalyticsPeriodType.year => 'yearly',
  };
}

String _signedInt(int value) => value > 0 ? '+$value' : '$value';

String _signedNumber(double value) {
  final formatted = value.toStringAsFixed(1);
  return value > 0 ? '+$formatted' : formatted;
}

String _signedPercent(double? value) {
  if (value == null) return 'n/a';
  return '${_signedNumber(value)}%';
}
