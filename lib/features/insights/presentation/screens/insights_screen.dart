import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/insights/application/controllers/insights_provider.dart';
import 'package:nuvora/features/insights/presentation/widgets/insights_charts_section.dart';
import 'package:nuvora/features/insights/presentation/widgets/insights_period_section.dart';
import 'package:nuvora/features/insights/presentation/widgets/insights_recommendations_section.dart';
import 'package:nuvora/features/insights/presentation/widgets/productivity_metrics_section.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key, this.onOpenTasks, this.onOpenCalendar});

  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);
    final productivityColumns = AppResponsive.adaptiveColumns(
      context,
      mobile: 1,
      tablet: 2,
      desktop: 3,
    );

    final metricsAsync = ref.watch(insightsMetricsProvider);
    if (!metricsAsync.hasValue) {
      if (metricsAsync.hasError) {
        final error = metricsAsync.error;
        final sourceKeys = error is InsightsDataLoadException
            ? error.sources
            : const ['analytics data'];
        final failedSources = sourceKeys
            .map(
              (source) => switch (source) {
                'tasks' => strings.insightsSourceTasks,
                'notes' => strings.insightsSourceNotes,
                'reminders' => strings.insightsSourceReminders,
                _ => strings.insightsSourceAnalytics,
              },
            )
            .toList();
        final sourceLabel = failedSources.length == 1
            ? failedSources.single
            : strings.insightsSourcesAnd(
                failedSources.take(failedSources.length - 1).join(', '),
                failedSources.last,
              );
        return Scaffold(
          body: AppEmptyState(
            icon: Icons.error_outline,
            title: strings.insightsLoadError,
            detail: strings.insightsLoadSources(sourceLabel),
            description: strings.loadDataRetry,
            button: ElevatedButton.icon(
              onPressed: () {
                ref
                  ..invalidate(tasksProvider)
                  ..invalidate(unfilteredActiveNotesProvider)
                  ..invalidate(remindersProvider);
              },
              icon: const Icon(Icons.refresh),
              label: Text(strings.calendarTryAgain),
            ),
          ),
        );
      }

      return Scaffold(body: AppLoadingState(label: strings.insightsLoading));
    }

    final metrics = metricsAsync.requireValue;
    final completionRate = metrics.completionRate;
    final completed = metrics.completedTasks;
    final score = metrics.productivityScore;
    final createdNotesThisWeek = metrics.createdNotesThisWeek;
    final hasAnyData = metrics.hasAnyData;
    final pending = metrics.pendingTasks;
    final totalSignals = metrics.totalSignals;

    return Scaffold(
      body: SafeArea(
        child: FadeSlideIn(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.lg,
                  horizontalPadding,
                  100,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.navigationInsights,
                      style: AppTypography.displayLarge.copyWith(
                        fontSize:
                            AppTypography.displayLarge.fontSize! * titleScale,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      strings.insightsIntro,
                      style: AppTypography.bodyMedium.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const InsightsPeriodSection(),
                    const SizedBox(height: AppSpacing.md),
                    const ProductivityMetricsSection(),
                    const SizedBox(height: AppSpacing.md),
                    const InsightsChartsSection(),
                    const SizedBox(height: AppSpacing.md),
                    InsightsRecommendationsSection(
                      onOpenTasks: onOpenTasks,
                      onOpenCalendar: onOpenCalendar,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AnimatedContainer(
                      duration: AppMotion.duration,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Text(
                        strings.insightsSignals(totalSignals),
                        style: AppTypography.labelSmall.copyWith(
                          color: context.appTextSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      strings.insightsCurrentOverview,
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (!hasAnyData) ...[
                      _InsightsCard(
                        title: strings.insightsJourneyStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.rocket_launch_outlined,
                                  color: context.appPrimary,
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    strings.insightsJourneyHint,
                                    style: AppTypography.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ElevatedButton.icon(
                              onPressed: null,
                              icon: const Icon(Icons.auto_graph),
                              label: Text(strings.insightsGenerateFirst),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    _InsightsCard(
                      title: strings.insightsProductivityScore,
                      child: AnimatedSwitcher(
                        duration: AppMotion.duration,
                        child: hasAnyData
                            ? Row(
                                key: const ValueKey('score-data'),
                                children: [
                                  _ScoreRing(
                                    score: score.clamp(0, 100).toDouble(),
                                  ),
                                  const SizedBox(width: AppSpacing.lg),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${score.clamp(0, 100)} / 100',
                                          style: AppTypography.headlineLarge,
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          strings.insightsScoreBasis,
                                          style: AppTypography.bodySmall
                                              .copyWith(
                                                color: context.appTextSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : _CardPlaceholder(
                                key: const ValueKey('score-empty'),
                                message: strings.insightsScoreEmpty,
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _InsightsCard(
                      title: strings.insightsCurrentTotals,
                      child: GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: productivityColumns,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        childAspectRatio: 1.35,
                        children: [
                          _MiniMetricCard(
                            label: strings.homeCompleted,
                            value: insightsInteger(context, completed),
                          ),
                          _MiniMetricCard(
                            label: strings.taskPending,
                            value: insightsInteger(context, pending),
                          ),
                          _MiniMetricCard(
                            label: strings.navigationNotes,
                            value: insightsInteger(context, metrics.totalNotes),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AnimatedOpacity(
                      duration: AppMotion.duration,
                      opacity: hasAnyData ? 1 : 0.92,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: context.appSurfaceSecondary,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          border: Border.all(color: context.appBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.insightsSummary,
                              style: AppTypography.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _MetricRow(
                              label: strings.insightsCompletionArchived,
                              value: metrics.totalTasks == 0
                                  ? strings.insightsNotAvailable
                                  : '${(completionRate * 100).round()}%',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _MetricRow(
                              label: strings.insightsNotesThisWeek,
                              value: insightsInteger(
                                context,
                                createdNotesThisWeek,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              strings.insightsNoCompletionDates,
                              style: AppTypography.bodySmall.copyWith(
                                color: context.appTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: context.appTextSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(value, style: AppTypography.labelLarge),
      ],
    );
  }
}

class _CardPlaceholder extends StatelessWidget {
  const _CardPlaceholder({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appSurfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Text(
        message,
        style: AppTypography.bodySmall.copyWith(
          color: context.appTextSecondary,
        ),
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: score / 100,
            strokeWidth: 7,
            backgroundColor: context.appSurfaceSecondary,
            valueColor: AlwaysStoppedAnimation<Color>(context.appPrimary),
          ),
          Text('${score.round()}', style: AppTypography.labelLarge),
        ],
      ),
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({required this.label, required this.value});

  final String label;
  final String value;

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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTypography.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTypography.headlineMedium),
        ],
      ),
    );
  }
}
