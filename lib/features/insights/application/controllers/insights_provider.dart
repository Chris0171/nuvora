import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/domain/models/insights_metrics.dart';
import 'package:nuvora/features/insights/domain/services/insights_calculator.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

class InsightsDataLoadException implements Exception {
  InsightsDataLoadException(Iterable<String> sources, this.cause)
    : sources = List.unmodifiable(sources);

  final List<String> sources;
  final Object cause;

  @override
  String toString() => 'Could not load insights from ${sources.join(', ')}';
}

final insightsMetricsProvider = FutureProvider<InsightsMetrics>((ref) async {
  final tasksFuture = _capture(ref.watch(tasksProvider.future));
  final notesFuture = _capture(ref.watch(unfilteredActiveNotesProvider.future));
  final remindersFuture = _capture(ref.watch(remindersProvider.future));
  final tasks = await tasksFuture;
  final notes = await notesFuture;
  final reminders = await remindersFuture;
  final failedSources = [
    if (tasks.error != null) 'tasks',
    if (notes.error != null) 'notes',
    if (reminders.error != null) 'reminders',
  ];
  if (failedSources.isNotEmpty) {
    final firstFailure = [
      tasks,
      notes,
      reminders,
    ].firstWhere((result) => result.error != null);
    Error.throwWithStackTrace(
      InsightsDataLoadException(failedSources, firstFailure.error!),
      firstFailure.stackTrace ?? StackTrace.current,
    );
  }

  return const InsightsCalculator().calculate(
    tasks: tasks.value!,
    notes: notes.value!,
    reminders: reminders.value!,
    now: DateTime.now(),
  );
});

class _SourceLoadResult<T> {
  const _SourceLoadResult({this.value, this.error, this.stackTrace});

  final T? value;
  final Object? error;
  final StackTrace? stackTrace;
}

Future<_SourceLoadResult<T>> _capture<T>(Future<T> future) async {
  try {
    return _SourceLoadResult(value: await future);
  } catch (error, stackTrace) {
    return _SourceLoadResult(error: error, stackTrace: stackTrace);
  }
}
