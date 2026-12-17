import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';
import 'package:nuvora/features/insights/domain/services/insights_calculator.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

class InsightsDataLoadException implements Exception {
  InsightsDataLoadException(Iterable<String> sources)
    : sources = List.unmodifiable(sources);

  final List<String> sources;
}

final insightsMetricsProvider = Provider<AsyncValue<InsightsMetrics>>((ref) {
  final tasks = ref.watch(tasksProvider);
  final notes = ref.watch(notesProvider);
  final reminders = ref.watch(remindersProvider);

  final failedSources = [
    if (tasks.hasError) 'tasks',
    if (notes.hasError) 'notes',
    if (reminders.hasError) 'reminders',
  ];
  if (failedSources.isNotEmpty) {
    final stackTrace = tasks.hasError
        ? tasks.stackTrace
        : notes.hasError
        ? notes.stackTrace
        : reminders.stackTrace;
    return AsyncError<InsightsMetrics>(
      InsightsDataLoadException(failedSources),
      stackTrace ?? StackTrace.current,
    );
  }

  if (!tasks.hasValue || !notes.hasValue || !reminders.hasValue) {
    return const AsyncLoading<InsightsMetrics>();
  }

  return AsyncData(
    const InsightsCalculator().calculate(
      tasks: tasks.requireValue,
      notes: notes.requireValue,
      reminders: reminders.requireValue,
      now: DateTime.now(),
    ),
  );
});
