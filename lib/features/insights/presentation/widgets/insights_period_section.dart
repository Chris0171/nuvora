import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';

class InsightsPeriodSection extends ConsumerWidget {
  const InsightsPeriodSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final period = ref.watch(selectedInsightsPeriodProvider);
    final result = ref.watch(insightsPeriodResultProvider);
    final periodController = ref.read(selectedInsightsPeriodProvider.notifier);
    final localizations = MaterialLocalizations.of(context);
    final isCurrent = period.isCurrentPeriod();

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
          Text('Historical snapshots', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: AnalyticsPeriodType.values.map((type) {
              return ChoiceChip(
                label: Text(_periodTypeLabel(type)),
                selected: period.type == type,
                onSelected: (_) {
                  periodController.state = AnalyticsPeriod(
                    type: type,
                    anchor: period.anchorDate,
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              IconButton(
                tooltip:
                    'Previous ${_periodTypeLabel(period.type).toLowerCase()}',
                onPressed: () => periodController.state = period.shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _periodLabel(localizations, period),
                  textAlign: TextAlign.center,
                  style: AppTypography.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Next ${_periodTypeLabel(period.type).toLowerCase()}',
                onPressed: period.canNavigateForward()
                    ? () => periodController.state = period.shift(1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isCurrent
                  ? null
                  : () {
                      periodController.state = AnalyticsPeriod(
                        type: period.type,
                        anchor: DateTime.now(),
                      );
                    },
              child: Text(
                period.type == AnalyticsPeriodType.day
                    ? 'Today'
                    : 'Current ${_periodTypeLabel(period.type).toLowerCase()}',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          result.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading historical insights',
                ),
              ),
            ),
            error: (error, stackTrace) => _PeriodError(
              onRetry: () => ref.invalidate(insightsPeriodResultProvider),
            ),
            data: (periodResult) =>
                _PeriodSnapshotSummary(result: periodResult),
          ),
        ],
      ),
    );
  }
}

class _PeriodSnapshotSummary extends StatelessWidget {
  const _PeriodSnapshotSummary({required this.result});

  final InsightsPeriodResult result;

  @override
  Widget build(BuildContext context) {
    if (result.coverage == InsightsPeriodCoverage.noData) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.appSurfaceSecondary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Text(
          'No snapshots recorded for this period.',
          style: AppTypography.bodyMedium.copyWith(
            color: context.appTextSecondary,
          ),
        ),
      );
    }

    final latest = result.latestSnapshot!;
    final partial = result.coverage == InsightsPeriodCoverage.partial;
    final availableDays = result.availableSnapshotCount;
    final expectedDays = result.expectedSnapshotCount;
    final dayLabel = expectedDays == 1 ? 'day' : 'days';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              partial ? Icons.info_outline : Icons.check_circle_outline,
              size: 20,
              color: partial ? context.appWarning : context.appSuccess,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                partial ? 'Partial data' : 'Complete daily coverage',
                style: AppTypography.labelLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$availableDays of $expectedDays $dayLabel with snapshots.',
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Latest recorded state · ${latest.periodDate}',
          style: AppTypography.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        _SnapshotMetricRow(label: 'Tasks', value: '${latest.totalTasks}'),
        _SnapshotMetricRow(
          label: 'Completed tasks',
          value: '${latest.completedTasks}',
        ),
        _SnapshotMetricRow(
          label: 'Pending tasks',
          value: '${latest.pendingTasks}',
        ),
        _SnapshotMetricRow(
          label: 'Completion rate',
          value: latest.totalTasks == 0
              ? 'Not available'
              : '${(latest.completionRate * 100).round()}%',
        ),
        _SnapshotMetricRow(
          label: 'Productivity score',
          value: '${latest.productivityScore}/100',
        ),
        _SnapshotMetricRow(label: 'Notes', value: '${latest.totalNotes}'),
        _SnapshotMetricRow(
          label: 'Active reminders',
          value: '${latest.activeReminders}/${latest.totalReminders}',
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Showing the last snapshot in this period; metrics are not summed.',
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Task totals include archived tasks and describe saved state, not '
          'completions during this period.',
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
      ],
    );
  }
}

class _SnapshotMetricRow extends StatelessWidget {
  const _SnapshotMetricRow({required this.label, required this.value});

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
              style: AppTypography.bodyMedium.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ),
          Text(value, style: AppTypography.labelLarge),
        ],
      ),
    );
  }
}

class _PeriodError extends StatelessWidget {
  const _PeriodError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Could not load snapshots for this period.',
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

String _periodTypeLabel(AnalyticsPeriodType type) {
  return switch (type) {
    AnalyticsPeriodType.day => 'Day',
    AnalyticsPeriodType.week => 'Week',
    AnalyticsPeriodType.month => 'Month',
    AnalyticsPeriodType.year => 'Year',
  };
}

String _periodLabel(
  MaterialLocalizations localizations,
  AnalyticsPeriod period,
) {
  return switch (period.type) {
    AnalyticsPeriodType.day => localizations.formatMediumDate(period.startDate),
    AnalyticsPeriodType.week =>
      '${localizations.formatMediumDate(period.startDate)} – '
          '${localizations.formatMediumDate(period.endDate)}',
    AnalyticsPeriodType.month => localizations.formatMonthYear(
      period.startDate,
    ),
    AnalyticsPeriodType.year => '${period.startDate.year}',
  };
}
