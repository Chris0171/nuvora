import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';

enum InsightRecommendationCategory {
  taskManagement,
  consistency,
  focus,
  reminders,
  productivityTrends,
}

enum InsightRecommendationPriority { informational, suggested, attention }

enum InsightRecommendationAction { none, tasks, calendar }

enum InsightsRecommendationState {
  available,
  noRecommendations,
  insufficientData,
}

class RecommendationEvidence {
  const RecommendationEvidence({
    required this.label,
    required this.value,
    required this.source,
  });

  final String label;
  final String value;
  final String source;
}

class InsightRecommendation {
  InsightRecommendation({
    required this.id,
    required this.category,
    required this.title,
    required this.explanation,
    required this.priority,
    required this.period,
    required this.generatedAt,
    required List<RecommendationEvidence> evidence,
    this.action = InsightRecommendationAction.none,
    this.actionLabel,
  }) : evidence = List.unmodifiable(evidence);

  final String id;
  final InsightRecommendationCategory category;
  final String title;
  final String explanation;
  final InsightRecommendationPriority priority;
  final AnalyticsPeriod period;
  final DateTime generatedAt;
  final List<RecommendationEvidence> evidence;
  final InsightRecommendationAction action;
  final String? actionLabel;
}

class InsightsRecommendations {
  InsightsRecommendations({
    required this.period,
    required this.generatedAt,
    required this.state,
    required List<InsightRecommendation> recommendations,
  }) : recommendations = List.unmodifiable(recommendations);

  final AnalyticsPeriod period;
  final DateTime generatedAt;
  final InsightsRecommendationState state;
  final List<InsightRecommendation> recommendations;
}
