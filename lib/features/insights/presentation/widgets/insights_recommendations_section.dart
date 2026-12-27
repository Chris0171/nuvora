import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/features/insights/application/controllers/insights_recommendations_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/domain/models/insight_recommendation.dart';
import 'package:nuvora/features/insights/domain/services/insights_recommendation_engine.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class InsightsRecommendationsSection extends ConsumerWidget {
  const InsightsRecommendationsSection({
    super.key,
    this.onOpenTasks,
    this.onOpenCalendar,
  });

  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.shrink();

    final recommendations = ref.watch(
      insightsRecommendationsProvider(
        Localizations.localeOf(context).languageCode,
      ),
    );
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
          Text(
            AppLocalizations.of(context)!.insightsRecommendations,
            style: AppTypography.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppLocalizations.of(context)!.insightsRecommendationsIntro,
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          recommendations.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: AppLocalizations.of(
                    context,
                  )!.insightsRecommendationsLoading,
                ),
              ),
            ),
            error: (error, stackTrace) => _RecommendationError(
              onRetry: () {
                ref
                  ..invalidate(insightsRecommendationsProvider)
                  ..invalidate(productivityMetricsProvider)
                  ..invalidate(insightsPeriodResultProvider)
                  ..invalidate(activeTasksProvider)
                  ..invalidate(categoriesProvider)
                  ..invalidate(remindersProvider);
              },
            ),
            data: (value) => _RecommendationContent(
              result: value,
              onOpenTasks: onOpenTasks,
              onOpenCalendar: onOpenCalendar,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppLocalizations.of(context)!.insightsRecommendationsThresholds(
              InsightsRecommendationThresholds.minimumPendingTasks,
              InsightsRecommendationThresholds.minimumOverdueTasks,
              InsightsRecommendationThresholds.minimumHighPriorityPendingTasks,
              InsightsRecommendationThresholds.minimumPendingTasksInCategory,
              InsightsRecommendationThresholds.minimumOverdueReminders,
              InsightsRecommendationThresholds.minimumUpcomingReminders,
              (InsightsRecommendationThresholds.dominantCategoryShare * 100)
                  .round(),
              InsightsRecommendationThresholds.minimumCompletedTasksForFocus,
              InsightsRecommendationThresholds
                  .minimumCompletionRateChangePercentagePoints
                  .round(),
              InsightsRecommendationThresholds.minimumPendingTaskStateChange,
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

class _RecommendationContent extends StatelessWidget {
  const _RecommendationContent({
    required this.result,
    required this.onOpenTasks,
    required this.onOpenCalendar,
  });

  final InsightsRecommendations result;
  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context) {
    if (result.state == InsightsRecommendationState.insufficientData) {
      final current = result.period.isCurrentPeriod(today: result.generatedAt);
      return _EmptyRecommendations(
        icon: Icons.insights_outlined,
        message: current
            ? AppLocalizations.of(
                context,
              )!.insightsRecommendationsInsufficientCurrent
            : AppLocalizations.of(
                context,
              )!.insightsRecommendationsInsufficientHistory,
      );
    }
    if (result.state == InsightsRecommendationState.noRecommendations) {
      return _EmptyRecommendations(
        icon: Icons.check_circle_outline,
        message: AppLocalizations.of(context)!.insightsRecommendationsNone,
      );
    }

    return Column(
      children: result.recommendations
          .map(
            (recommendation) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _RecommendationCard(
                recommendation: recommendation,
                onOpenTasks: onOpenTasks,
                onOpenCalendar: onOpenCalendar,
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _EmptyRecommendations extends StatelessWidget {
  const _EmptyRecommendations({required this.icon, required this.message});

  final IconData icon;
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.appPrimary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.onOpenTasks,
    required this.onOpenCalendar,
  });

  final InsightRecommendation recommendation;
  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context) {
    final action = switch (recommendation.action) {
      InsightRecommendationAction.tasks => onOpenTasks,
      InsightRecommendationAction.calendar => onOpenCalendar,
      InsightRecommendationAction.none => null,
    };
    final theme = Theme.of(context);
    final priorityColor = switch (recommendation.priority) {
      InsightRecommendationPriority.attention => theme.colorScheme.error,
      InsightRecommendationPriority.suggested => context.appPrimary,
      InsightRecommendationPriority.informational => context.appTextSecondary,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appSurfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _categoryIcon(recommendation.category),
                color: priorityColor,
                semanticLabel: _categoryLabel(
                  AppLocalizations.of(context)!,
                  recommendation.category,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            recommendation.title,
                            style: AppTypography.labelLarge,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          _priorityLabel(
                            AppLocalizations.of(context)!,
                            recommendation.priority,
                          ),
                          style: AppTypography.labelSmall.copyWith(
                            color: priorityColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      recommendation.explanation,
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (recommendation.evidence.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            ...recommendation.evidence.map(
              (evidence) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            evidence.label,
                            style: AppTypography.bodySmall.copyWith(
                              color: context.appTextSecondary,
                            ),
                          ),
                          Text(
                            evidence.source,
                            style: AppTypography.bodySmall.copyWith(
                              color: context.appTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        evidence.value,
                        textAlign: TextAlign.end,
                        style: AppTypography.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (action != null && recommendation.actionLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: action,
                icon: const Icon(Icons.arrow_forward),
                label: Text(recommendation.actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecommendationError extends StatelessWidget {
  const _RecommendationError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            AppLocalizations.of(context)!.insightsRecommendationsError,
            style: AppTypography.bodyMedium.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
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

IconData _categoryIcon(InsightRecommendationCategory category) {
  return switch (category) {
    InsightRecommendationCategory.taskManagement => Icons.checklist_outlined,
    InsightRecommendationCategory.consistency => Icons.event_repeat_outlined,
    InsightRecommendationCategory.focus => Icons.center_focus_strong_outlined,
    InsightRecommendationCategory.reminders =>
      Icons.notifications_active_outlined,
    InsightRecommendationCategory.productivityTrends =>
      Icons.trending_up_outlined,
  };
}

String _categoryLabel(
  AppLocalizations l10n,
  InsightRecommendationCategory category,
) {
  return switch (category) {
    InsightRecommendationCategory.taskManagement =>
      l10n.insightsRecommendationTaskManagement,
    InsightRecommendationCategory.consistency =>
      l10n.insightsRecommendationConsistency,
    InsightRecommendationCategory.focus => l10n.insightsRecommendationFocus,
    InsightRecommendationCategory.reminders =>
      l10n.insightsRecommendationReminders,
    InsightRecommendationCategory.productivityTrends =>
      l10n.insightsRecommendationTrends,
  };
}

String _priorityLabel(
  AppLocalizations l10n,
  InsightRecommendationPriority priority,
) {
  return switch (priority) {
    InsightRecommendationPriority.attention =>
      l10n.insightsRecommendationAttention,
    InsightRecommendationPriority.suggested =>
      l10n.insightsRecommendationSuggested,
    InsightRecommendationPriority.informational =>
      l10n.insightsRecommendationInformational,
  };
}
