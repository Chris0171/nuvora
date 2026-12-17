import 'package:nuvora/features/tasks/domain/entities/task.dart';

class TaskMetricsCalculator {
  const TaskMetricsCalculator();

  double calculateCompletionRate(List<Task> tasks) {
    if (tasks.isEmpty) return 0;
    return tasks.where((task) => task.isCompleted).length / tasks.length;
  }
}
