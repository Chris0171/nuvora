import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

class FirstWeekExperience {
  const FirstWeekExperience._();

  static int? dayNumber(DateTime? start, DateTime now) {
    if (start == null) return null;
    final first = DateTime.utc(start.year, start.month, start.day);
    final today = _calendarDay(now);
    final days = today.difference(first).inDays;
    return days >= 0 && days < 7 ? days + 1 : null;
  }

  static int recordedCreationDays({
    required DateTime start,
    required DateTime now,
    required List<Task> tasks,
    required List<Reminder> reminders,
  }) {
    final first = DateTime.utc(start.year, start.month, start.day);
    final today = _calendarDay(now);
    final dates = <String>{};
    for (final createdAt in [
      ...tasks
          .where((task) => task.deletedAt == null)
          .map((task) => task.createdAt),
      ...reminders
          .where((reminder) => reminder.deletedAt == null)
          .map((rem) => rem.createdAt),
    ]) {
      final date = _calendarDay(createdAt);
      if (!date.isBefore(first) &&
          !date.isAfter(today) &&
          date.difference(first).inDays < 7 &&
          !createdAt.isAfter(now)) {
        dates.add(AnalyticsPeriod.dateKeyFor(createdAt));
      }
    }
    return dates.length;
  }

  static FirstWeekSuggestion? suggestion({
    required UserSettings settings,
    required int day,
    required List<Task> tasks,
    required List<Reminder> reminders,
  }) {
    final availableTasks = tasks
        .where((task) => task.deletedAt == null)
        .toList();
    final pending = availableTasks.where(
      (task) => !task.archived && !task.isCompleted,
    );
    final hasReminders = reminders.any(
      (reminder) => !reminder.archived && reminder.deletedAt == null,
    );
    final goal = settings.userGoal?.goal;
    final candidates = <FirstWeekSuggestion>[
      if (day >= 4 && availableTasks.any((task) => task.isCompleted))
        FirstWeekSuggestion.insights,
      if (pending.isNotEmpty &&
          pending.every((task) => task.dueDate == null) &&
          (day >= 3 ||
              (day >= 2 &&
                  (goal == UserGoal.organizeTasks ||
                      goal == UserGoal.organizeWorkOrStudy))))
        FirstWeekSuggestion.planning,
      if (!hasReminders && (day >= 2 || goal == UserGoal.manageReminders))
        FirstWeekSuggestion.reminders,
      if (availableTasks.isEmpty) FirstWeekSuggestion.tasks,
    ];
    for (final candidate in candidates) {
      if (!settings.hasDismissedFirstWeekSuggestion(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  static DateTime _calendarDay(DateTime value) {
    final local = value.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }
}
