import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/productivity_metrics_provider.dart';
import 'package:nuvora/features/insights/domain/models/insight_recommendation.dart';
import 'package:nuvora/features/insights/domain/services/insights_recommendation_engine.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

final insightsRecommendationsProvider =
    FutureProvider.family<InsightsRecommendations, String>((
      ref,
      language,
    ) async {
      final metricsFuture = ref.watch(productivityMetricsProvider.future);
      final tasksFuture = ref.watch(activeTasksProvider.future);
      final categoriesFuture = ref.watch(categoriesProvider.future);
      final remindersFuture = ref.watch(remindersProvider.future);

      final metrics = await metricsFuture;
      final tasks = await tasksFuture;
      final categories = await categoriesFuture;
      final reminders = await remindersFuture;

      return const InsightsRecommendationEngine().generate(
        metrics: metrics,
        activeTasks: tasks,
        categories: categories,
        reminders: reminders,
        now: DateTime.now(),
        localizations: lookupAppLocalizations(Locale(language)),
      );
    });
