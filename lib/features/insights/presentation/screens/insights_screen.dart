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

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key, this.onOpenTasks, this.onOpenCalendar});

  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        final failedSources = error is InsightsDataLoadException
            ? error.sources
            : const ['analytics data'];
        return Scaffold(
          body: AppEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load insights',
            detail: 'Could not load ${failedSources.join(' and ')}.',
            description: 'Please try again.',
            button: ElevatedButton.icon(
              onPressed: () {
                ref
                  ..invalidate(tasksProvider)
                  ..invalidate(unfilteredActiveNotesProvider)
                  ..invalidate(remindersProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
        );
      }

      return const Scaffold(
        body: AppLoadingState(label: 'Loading insights...'),
      );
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
                      'Insights',
                      style: AppTypography.displayLarge.copyWith(
                        fontSize:
                            AppTypography.displayLarge.fontSize! * titleScale,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'A modern snapshot of your execution rhythm and knowledge flow.',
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
                        '$totalSignals tracked signals',
                        style: AppTypography.labelSmall.copyWith(
                          color: context.appTextSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Current overview',
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (!hasAnyData) ...[
                      _InsightsCard(
                        title: 'Your productivity journey starts here',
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
                                    'Create tasks and notes to unlock premium progress insights.',
                                    style: AppTypography.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ElevatedButton.icon(
                              onPressed: null,
                              icon: const Icon(Icons.auto_graph),
                              label: const Text('Generate first insights'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    _InsightsCard(
                      title: 'Productivity Score',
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
                                          'Based on saved task totals (including '
                                          'archived tasks) and note totals.',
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
                            : const _CardPlaceholder(
                                key: ValueKey('score-empty'),
                                message:
                                    'Complete a few tasks to unlock your score trend.',
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _InsightsCard(
                      title: 'Current totals · includes archived tasks',
                      child: GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: productivityColumns,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        childAspectRatio: 1.35,
                        children: [
                          _MiniMetricCard(
                            label: 'Completed',
                            value: '$completed',
                          ),
                          _MiniMetricCard(label: 'Pending', value: '$pending'),
                          _MiniMetricCard(
                            label: 'Notes',
                            value: '${metrics.totalNotes}',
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
                              'Insights Summary',
                              style: AppTypography.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _MetricRow(
                              label:
                                  'Completion rate (includes archived tasks)',
                              value: metrics.totalTasks == 0
                                  ? 'Not available'
                                  : '${(completionRate * 100).round()}%',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _MetricRow(
                              label: 'Notes created this week',
                              value: '$createdNotesThisWeek',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Task completion dates are not recorded, so '
                              'historical state changes are not treated as '
                              'completion events.',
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
