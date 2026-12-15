import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/search/application/global_search_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

final globalSearchControllerProvider = Provider<GlobalSearchController>((ref) {
  return GlobalSearchController(
    tasks: ref.read(taskControllerProvider),
    notes: ref.read(noteControllerProvider),
    reminders: ref.read(reminderControllerProvider),
  );
});

final globalSearchResultsProvider = FutureProvider.autoDispose
    .family<GlobalSearchResults, String>((ref, query) {
      return ref.read(globalSearchControllerProvider).search(query);
    });
