import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';
import 'package:nuvora/features/insights/presentation/widgets/productivity_metrics_section.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class InsightsPeriodSection extends ConsumerWidget {
  const InsightsPeriodSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final period = ref.watch(selectedInsightsPeriodProvider);
    final result = ref.watch(insightsPeriodResultProvider);
    final periodController = ref.read(selectedInsightsPeriodProvider.notifier);
    final localizations = MaterialLocalizations.of(context);
    final strings = AppLocalizations.of(context)!;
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
          Text(strings.insightsHistorical, style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: AnalyticsPeriodType.values.map((type) {
              return ChoiceChip(
                label: Text(_periodTypeLabel(strings, type)),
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
                tooltip: strings.insightsPreviousPeriod(
                  _periodTypeLabel(strings, period.type).toLowerCase(),
                ),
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
                tooltip: strings.insightsNextPeriod(
                  _periodTypeLabel(strings, period.type).toLowerCase(),
                ),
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
                    ? strings.notesToday
                    : strings.insightsCurrentPeriod(
                        _periodTypeLabel(strings, period.type).toLowerCase(),
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          result.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: strings.insightsLoadingHistory,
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
    final strings = AppLocalizations.of(context)!;
    if (result.coverage == InsightsPeriodCoverage.noData) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.appSurfaceSecondary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Text(
          strings.insightsNoSnapshots,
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
    final date = DateTime.parse(latest.periodDate);
    final formattedDate = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(date);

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
                partial
                    ? strings.insightsPartialData
                    : strings.insightsCompleteCoverage,
                style: AppTypography.labelLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          strings.insightsSnapshotCoverage(expectedDays, availableDays),
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          strings.insightsLatestState(formattedDate),
          style: AppTypography.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        _SnapshotMetricRow(
          label: strings.navigationTasks,
          value: insightsInteger(context, latest.totalTasks),
        ),
        _SnapshotMetricRow(
          label: strings.insightsCompletedTasks,
          value: insightsInteger(context, latest.completedTasks),
        ),
        _SnapshotMetricRow(
          label: strings.insightsPendingTasks,
          value: insightsInteger(context, latest.pendingTasks),
        ),
        _SnapshotMetricRow(
          label: strings.insightsCompletionRate,
          value: latest.totalTasks == 0
              ? strings.insightsNotAvailable
              : '${(latest.completionRate * 100).round()}%',
        ),
        _SnapshotMetricRow(
          label: strings.insightsProductivityScore,
          value: '${latest.productivityScore}/100',
        ),
        _SnapshotMetricRow(
          label: strings.navigationNotes,
          value: insightsInteger(context, latest.totalNotes),
        ),
        _SnapshotMetricRow(
          label: strings.insightsActiveReminders,
          value:
              '${insightsInteger(context, latest.activeReminders)}/${insightsInteger(context, latest.totalReminders)}',
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          strings.insightsLatestOnly,
          style: AppTypography.bodySmall.copyWith(
            color: context.appTextSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          strings.insightsTaskStateDisclaimer,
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
            AppLocalizations.of(context)!.insightsSnapshotsError,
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

String _periodTypeLabel(AppLocalizations strings, AnalyticsPeriodType type) {
  return switch (type) {
    AnalyticsPeriodType.day => strings.calendarDay,
    AnalyticsPeriodType.week => strings.calendarWeek,
    AnalyticsPeriodType.month => strings.calendarMonth,
    AnalyticsPeriodType.year => strings.insightsYear,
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
