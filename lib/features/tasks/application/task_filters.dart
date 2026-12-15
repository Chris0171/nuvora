import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

enum TaskStatusFilter { active, pending, completed, archived }

enum TaskDateFilter {
  any,
  today,
  tomorrow,
  thisWeek,
  upcoming,
  overdue,
  custom,
}

class TaskFilters {
  const TaskFilters({
    this.status = TaskStatusFilter.active,
    this.priority,
    this.categoryId,
    this.uncategorizedOnly = false,
    this.date = TaskDateFilter.any,
    this.customStartDate,
    this.customEndDate,
  }) : assert(!(categoryId != null && uncategorizedOnly)),
       assert((customStartDate == null) == (customEndDate == null));

  final TaskStatusFilter status;
  final Priority? priority;
  final String? categoryId;
  final bool uncategorizedOnly;
  final TaskDateFilter date;
  final DateTime? customStartDate;
  final DateTime? customEndDate;

  bool get hasActiveFilters =>
      status != TaskStatusFilter.active ||
      priority != null ||
      categoryId != null ||
      uncategorizedOnly ||
      date != TaskDateFilter.any;

  int get activeFilterCount =>
      (status == TaskStatusFilter.active ? 0 : 1) +
      (priority == null ? 0 : 1) +
      (categoryId != null || uncategorizedOnly ? 1 : 0) +
      (date == TaskDateFilter.any ? 0 : 1);

  TaskFilters copyWith({TaskStatusFilter? status}) {
    return TaskFilters(
      status: status ?? this.status,
      priority: priority,
      categoryId: categoryId,
      uncategorizedOnly: uncategorizedOnly,
      date: date,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
    );
  }

  List<Task> applyTo(Iterable<Task> tasks, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());

    return tasks
        .where((task) {
          if (task.deletedAt != null || !_matchesStatus(task)) {
            return false;
          }
          if (priority != null && task.priority != priority) {
            return false;
          }
          if (categoryId != null && task.categoryId != categoryId) {
            return false;
          }
          if (uncategorizedOnly && task.categoryId != null) {
            return false;
          }
          return _matchesDate(task, today);
        })
        .toList(growable: false);
  }

  bool _matchesStatus(Task task) {
    switch (status) {
      case TaskStatusFilter.active:
        return !task.archived;
      case TaskStatusFilter.pending:
        return !task.archived && !task.isCompleted;
      case TaskStatusFilter.completed:
        return !task.archived && task.isCompleted;
      case TaskStatusFilter.archived:
        return task.archived;
    }
  }

  bool _matchesDate(Task task, DateTime today) {
    if (date == TaskDateFilter.any) {
      return true;
    }

    final dueDate = task.dueDate;
    if (dueDate == null) {
      return false;
    }
    final dueDay = _dateOnly(dueDate);

    switch (date) {
      case TaskDateFilter.any:
        return true;
      case TaskDateFilter.today:
        return dueDay == today;
      case TaskDateFilter.tomorrow:
        return dueDay == today.add(const Duration(days: 1));
      case TaskDateFilter.thisWeek:
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        final nextWeekStart = weekStart.add(const Duration(days: 7));
        return !dueDay.isBefore(weekStart) && dueDay.isBefore(nextWeekStart);
      case TaskDateFilter.upcoming:
        return dueDay.isAfter(today);
      case TaskDateFilter.overdue:
        return dueDay.isBefore(today) && !task.isCompleted;
      case TaskDateFilter.custom:
        final start = customStartDate;
        final end = customEndDate;
        return start != null &&
            end != null &&
            !end.isBefore(start) &&
            !dueDay.isBefore(_dateOnly(start)) &&
            !dueDay.isAfter(_dateOnly(end));
    }
  }

  DateTime _dateOnly(DateTime date) {
    final localDate = date.toLocal();
    return DateTime(localDate.year, localDate.month, localDate.day);
  }
}
