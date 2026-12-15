import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

class GlobalSearchResults {
  const GlobalSearchResults({
    required this.tasks,
    required this.notes,
    required this.reminders,
  });

  const GlobalSearchResults.empty()
    : tasks = const <Task>[],
      notes = const <Note>[],
      reminders = const <Reminder>[];

  final List<Task> tasks;
  final List<Note> notes;
  final List<Reminder> reminders;

  bool get isEmpty => tasks.isEmpty && notes.isEmpty && reminders.isEmpty;
}

class GlobalSearchController {
  const GlobalSearchController({
    required this.tasks,
    required this.notes,
    required this.reminders,
  });

  final TaskController tasks;
  final NoteController notes;
  final ReminderController reminders;

  Future<GlobalSearchResults> search(String query) async {
    final cleanedQuery = query.trim();
    if (cleanedQuery.isEmpty) return const GlobalSearchResults.empty();

    final tasksFuture = tasks.searchTasks(cleanedQuery);
    final notesFuture = notes.searchAllNotes(cleanedQuery);
    final remindersFuture = reminders.searchReminders(cleanedQuery);
    await Future.wait<void>([
      tasksFuture.then<void>((_) {}),
      notesFuture.then<void>((_) {}),
      remindersFuture.then<void>((_) {}),
    ]);

    return GlobalSearchResults(
      tasks: await tasksFuture,
      notes: await notesFuture,
      reminders: await remindersFuture,
    );
  }

  Future<Task?> findTaskById(String taskId) async {
    for (final task in await tasks.loadTasks()) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  Future<Note?> findNoteById(String noteId) async {
    for (final note in await notes.loadNotes()) {
      if (note.id == noteId) return note;
    }
    return null;
  }

  Future<Reminder?> findReminderById(String reminderId) {
    return reminders.getReminderById(reminderId);
  }
}
