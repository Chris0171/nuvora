class InsightsMetrics {
  const InsightsMetrics({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.completionRate,
    required this.productivityScore,
    required this.consistencyLevel,
    required this.completedThisWeek,
    required this.createdNotesThisWeek,
    required this.weeklyProductivity,
    required this.currentStreakDays,
    required this.bestStreakDays,
    required this.totalSignals,
    required this.hasAnyData,
    required this.weeklyBars,
    required this.totalNotes,
    required this.totalReminders,
    required this.activeReminders,
    required this.inactiveReminders,
  });

  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final double completionRate;
  final int productivityScore;
  final String consistencyLevel;
  final int completedThisWeek;
  final int createdNotesThisWeek;
  final int weeklyProductivity;
  final int currentStreakDays;
  final int bestStreakDays;
  final int totalSignals;
  final bool hasAnyData;
  final List<double> weeklyBars;
  final int totalNotes;
  final int totalReminders;
  final int activeReminders;
  final int inactiveReminders;
}
