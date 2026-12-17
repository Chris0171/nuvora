import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/entities/insights_period_result.dart';

enum ProductivityMetricAvailability { available, unavailable }

class CompletionMetric {
  const CompletionMetric({
    required this.asOfPeriod,
    required this.availability,
    required this.explanation,
    this.totalTasks,
    this.completedTasks,
    this.pendingTasks,
    this.overdueTasks,
    this.completionRate,
  });

  final AnalyticsPeriod asOfPeriod;
  final ProductivityMetricAvailability availability;
  final String explanation;
  final int? totalTasks;
  final int? completedTasks;
  final int? pendingTasks;
  final int? overdueTasks;
  final double? completionRate;

  bool get isAvailable =>
      availability == ProductivityMetricAvailability.available;
}

class ConsistencyMetric {
  const ConsistencyMetric({
    required this.period,
    required this.recordedSnapshotDays,
    required this.expectedSnapshotDays,
    required this.explanation,
  });

  final AnalyticsPeriod period;
  final int recordedSnapshotDays;
  final int expectedSnapshotDays;
  final String explanation;

  bool get isAvailable => false;
}

class StreakMetric {
  const StreakMetric({
    required this.period,
    required this.recordedSnapshotDays,
    required this.expectedSnapshotDays,
    required this.explanation,
  });

  final AnalyticsPeriod period;
  final int recordedSnapshotDays;
  final int expectedSnapshotDays;
  final String explanation;

  bool get isAvailable => false;
}

class FocusCategoryDistribution {
  const FocusCategoryDistribution({
    required this.categoryId,
    required this.label,
    required this.taskCount,
    required this.share,
  });

  final String? categoryId;
  final String label;
  final int taskCount;
  final double share;
}

class FocusPriorityDistribution {
  const FocusPriorityDistribution({
    required this.priority,
    required this.taskCount,
    required this.share,
  });

  final Priority priority;
  final int taskCount;
  final double share;
}

class FocusMetric {
  FocusMetric({
    required this.asOfPeriod,
    required this.availability,
    required this.explanation,
    this.completedTaskCount,
    List<FocusCategoryDistribution> categories = const [],
    List<FocusPriorityDistribution> priorities = const [],
  }) : categories = List.unmodifiable(categories),
       priorities = List.unmodifiable(priorities);

  final AnalyticsPeriod asOfPeriod;
  final ProductivityMetricAvailability availability;
  final String explanation;
  final int? completedTaskCount;
  final List<FocusCategoryDistribution> categories;
  final List<FocusPriorityDistribution> priorities;

  bool get isAvailable =>
      availability == ProductivityMetricAvailability.available;
}

class ProductivityTrendMetric {
  const ProductivityTrendMetric({
    required this.periodResult,
    required this.comparisonPeriodResult,
    required this.availability,
    this.unavailableReason,
  });

  final InsightsPeriodResult periodResult;
  final InsightsPeriodResult comparisonPeriodResult;
  final ProductivityMetricAvailability availability;
  final String? unavailableReason;

  bool get isAvailable =>
      availability == ProductivityMetricAvailability.available;

  int? get completedTaskStateChange {
    if (!isAvailable) return null;
    return periodResult.latestSnapshot!.completedTasks -
        comparisonPeriodResult.latestSnapshot!.completedTasks;
  }

  double? get completedTaskRelativeChangePercent {
    if (!isAvailable) return null;
    final previous = comparisonPeriodResult.latestSnapshot!.completedTasks;
    if (previous == 0) return null;
    return completedTaskStateChange! / previous * 100;
  }

  double? get completionRateChangePercentagePoints {
    if (!isAvailable) return null;
    if (periodResult.latestSnapshot!.totalTasks == 0 ||
        comparisonPeriodResult.latestSnapshot!.totalTasks == 0) {
      return null;
    }
    return (periodResult.latestSnapshot!.completionRate -
            comparisonPeriodResult.latestSnapshot!.completionRate) *
        100;
  }

  double? get completionRateRelativeChangePercent {
    if (!isAvailable) return null;
    if (periodResult.latestSnapshot!.totalTasks == 0 ||
        comparisonPeriodResult.latestSnapshot!.totalTasks == 0) {
      return null;
    }
    final previous = comparisonPeriodResult.latestSnapshot!.completionRate;
    if (previous == 0) return null;
    return (periodResult.latestSnapshot!.completionRate - previous) /
        previous *
        100;
  }
}

class ProductivityMetrics {
  const ProductivityMetrics({
    required this.selectedPeriod,
    required this.completion,
    required this.consistency,
    required this.streak,
    required this.focus,
    required this.trends,
  });

  final AnalyticsPeriod selectedPeriod;
  final CompletionMetric completion;
  final ConsistencyMetric consistency;
  final StreakMetric streak;
  final FocusMetric focus;
  final ProductivityTrendMetric trends;
}
