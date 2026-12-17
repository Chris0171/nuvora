import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';

class InsightsSnapshot {
  const InsightsSnapshot._({
    required this.id,
    required this.periodDate,
    required this.capturedAt,
    required this.metricsSchemaVersion,
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.completionRate,
    required this.productivityScore,
    required this.completedThisWeek,
    required this.createdNotesThisWeek,
    required this.weeklyProductivity,
    required this.totalNotes,
    required this.totalReminders,
    required this.activeReminders,
    required this.inactiveReminders,
  });

  static const currentMetricsSchemaVersion = 1;

  final String id;
  final String periodDate;
  final DateTime capturedAt;
  final int metricsSchemaVersion;
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final double completionRate;
  final int productivityScore;
  final int completedThisWeek;
  final int createdNotesThisWeek;
  final int weeklyProductivity;
  final int totalNotes;
  final int totalReminders;
  final int activeReminders;
  final int inactiveReminders;

  factory InsightsSnapshot({
    required String id,
    required String periodDate,
    required DateTime capturedAt,
    required int metricsSchemaVersion,
    required int totalTasks,
    required int completedTasks,
    required int pendingTasks,
    required double completionRate,
    required int productivityScore,
    required int completedThisWeek,
    required int createdNotesThisWeek,
    required int weeklyProductivity,
    required int totalNotes,
    required int totalReminders,
    required int activeReminders,
    required int inactiveReminders,
  }) {
    _validatePeriodDate(periodDate);
    if (id != periodDate) {
      throw FormatException('Snapshot id must match its period date');
    }
    if (metricsSchemaVersion < 1) {
      throw FormatException('Metrics schema version must be positive');
    }
    final counts = [
      totalTasks,
      completedTasks,
      pendingTasks,
      completedThisWeek,
      createdNotesThisWeek,
      totalNotes,
      totalReminders,
      activeReminders,
      inactiveReminders,
    ];
    if (counts.any((count) => count < 0)) {
      throw FormatException('Snapshot counts cannot be negative');
    }
    if (completedTasks + pendingTasks != totalTasks) {
      throw FormatException('Task counts do not match the total');
    }
    if (activeReminders + inactiveReminders != totalReminders) {
      throw FormatException('Reminder counts do not match the total');
    }
    if (!completionRate.isFinite || completionRate < 0 || completionRate > 1) {
      throw FormatException('Completion rate must be between 0 and 1');
    }
    if (productivityScore < 0 ||
        productivityScore > 100 ||
        weeklyProductivity < 0 ||
        weeklyProductivity > 100) {
      throw FormatException('Productivity values must be between 0 and 100');
    }

    return InsightsSnapshot._(
      id: id,
      periodDate: periodDate,
      capturedAt: capturedAt.toUtc(),
      metricsSchemaVersion: metricsSchemaVersion,
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      pendingTasks: pendingTasks,
      completionRate: completionRate,
      productivityScore: productivityScore,
      completedThisWeek: completedThisWeek,
      createdNotesThisWeek: createdNotesThisWeek,
      weeklyProductivity: weeklyProductivity,
      totalNotes: totalNotes,
      totalReminders: totalReminders,
      activeReminders: activeReminders,
      inactiveReminders: inactiveReminders,
    );
  }

  factory InsightsSnapshot.fromMetrics({
    required DateTime capturedAt,
    required InsightsMetrics metrics,
  }) {
    final periodDate = periodDateFor(capturedAt);
    return InsightsSnapshot(
      id: periodDate,
      periodDate: periodDate,
      capturedAt: capturedAt,
      metricsSchemaVersion: currentMetricsSchemaVersion,
      totalTasks: metrics.totalTasks,
      completedTasks: metrics.completedTasks,
      pendingTasks: metrics.pendingTasks,
      completionRate: metrics.completionRate,
      productivityScore: metrics.productivityScore,
      completedThisWeek: metrics.completedThisWeek,
      createdNotesThisWeek: metrics.createdNotesThisWeek,
      weeklyProductivity: metrics.weeklyProductivity,
      totalNotes: metrics.totalNotes,
      totalReminders: metrics.totalReminders,
      activeReminders: metrics.activeReminders,
      inactiveReminders: metrics.inactiveReminders,
    );
  }

  static String periodDateFor(DateTime timestamp) {
    final localDate = timestamp.toLocal();
    return '${localDate.year.toString().padLeft(4, '0')}-'
        '${localDate.month.toString().padLeft(2, '0')}-'
        '${localDate.day.toString().padLeft(2, '0')}';
  }

  static void _validatePeriodDate(String periodDate) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(periodDate);
    if (match == null) {
      throw FormatException('Snapshot period date must use YYYY-MM-DD');
    }

    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final parsed = DateTime.utc(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Snapshot period date is invalid');
    }
  }
}
