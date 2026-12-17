import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

class TaskRecommendationService {
  const TaskRecommendationService();

  Task? recommendTask(List<Task> tasks, {required DateTime now}) {
    final pending = tasks.where((task) => !task.isCompleted).toList();
    if (pending.isEmpty) return null;

    final highPriority = pending
        .where(
          (task) =>
              task.priority == Priority.high ||
              task.priority == Priority.urgent,
        )
        .toList();
    if (highPriority.isNotEmpty) {
      return _sortByUrgency(highPriority).first;
    }

    final overdue = pending
        .where((task) => task.dueDate != null && task.dueDate!.isBefore(now))
        .toList();
    if (overdue.isNotEmpty) {
      return _sortByUrgency(overdue).first;
    }

    return _sortByUrgency(pending).first;
  }

  List<Task> _sortByUrgency(List<Task> tasks) {
    final sorted = [...tasks];
    sorted.sort((first, second) {
      if (first.dueDate == null && second.dueDate == null) return 0;
      if (first.dueDate == null) return 1;
      if (second.dueDate == null) return -1;
      return first.dueDate!.compareTo(second.dueDate!);
    });
    return sorted;
  }
}
