import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/services/task_metrics_calculator.dart';

class InsightsCalculator {
  const InsightsCalculator();

  InsightsMetrics calculate({
    required List<Task> tasks,
    required List<Note> notes,
    required List<Reminder> reminders,
    required DateTime now,
  }) {
    final completedTasks = tasks.where((task) => task.isCompleted).length;
    final pendingTasks = tasks.length - completedTasks;
    final rate = const TaskMetricsCalculator().calculateCompletionRate(tasks);
    final score = calculateProductivityScore(tasks, notes);
    final consistency = getConsistencyLevel(score);
    final weekStart = AnalyticsPeriod(
      type: AnalyticsPeriodType.week,
      anchor: now,
    ).startDate;
    final completedThisWeek = tasks
        .where((task) => task.isCompleted && task.updatedAt.isAfter(weekStart))
        .length;
    final localNow = now.toLocal();
    final createdNotesThisWeek = notes.where((note) {
      final createdAt = note.createdAt.toLocal();
      return !createdAt.isBefore(weekStart) && !createdAt.isAfter(localNow);
    }).length;
    final weeklyProductivity = ((rate * 100) * 0.7 + (score * 0.3)).round();
    final currentStreakDays = tasks
        .where((task) => task.isCompleted && _isSameDay(task.updatedAt, now))
        .length;
    final trackedReminders = reminders
        .where((reminder) => !reminder.archived && reminder.deletedAt == null)
        .toList(growable: false);
    final activeReminders = trackedReminders
        .where((reminder) => reminder.isActive)
        .length;

    return InsightsMetrics(
      totalTasks: tasks.length,
      completedTasks: completedTasks,
      pendingTasks: pendingTasks,
      completionRate: rate,
      productivityScore: score,
      consistencyLevel: consistency,
      completedThisWeek: completedThisWeek,
      createdNotesThisWeek: createdNotesThisWeek,
      weeklyProductivity: weeklyProductivity,
      currentStreakDays: currentStreakDays,
      bestStreakDays: completedThisWeek,
      totalSignals: tasks.length + notes.length,
      hasAnyData: tasks.isNotEmpty || notes.isNotEmpty,
      weeklyBars: List.unmodifiable([
        (completedThisWeek / 7).clamp(0, 1).toDouble(),
        rate.clamp(0, 1).toDouble(),
        (score / 100).clamp(0, 1).toDouble(),
        (createdNotesThisWeek / 7).clamp(0, 1).toDouble(),
        (weeklyProductivity / 100).clamp(0, 1).toDouble(),
        (completedTasks / (tasks.isEmpty ? 1 : tasks.length))
            .clamp(0, 1)
            .toDouble(),
        (notes.length /
                (notes.length + tasks.length == 0
                    ? 1
                    : notes.length + tasks.length))
            .clamp(0, 1)
            .toDouble(),
      ]),
      totalNotes: notes.length,
      totalReminders: trackedReminders.length,
      activeReminders: activeReminders,
      inactiveReminders: trackedReminders.length - activeReminders,
    );
  }

  double calculateFocusScore(List<Task> tasks) {
    return const TaskMetricsCalculator().calculateCompletionRate(tasks);
  }

  int calculateProductivityScore(List<Task> tasks, List<Note> notes) {
    final completedTasks = tasks.where((task) => task.isCompleted).length;
    return ((completedTasks * 10) + (notes.length * 2)).clamp(0, 100);
  }

  String getConsistencyLevel(int score) {
    if (score >= 75) return 'Excellent consistency';
    if (score >= 45) return 'Good consistency';
    return 'Low consistency';
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}
