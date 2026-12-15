import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/repositories/note_repository.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/search/application/global_search_controller.dart';
import 'package:nuvora/features/search/application/global_search_provider.dart';
import 'package:nuvora/features/search/presentation/screens/global_search_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';

class _UnusedTaskRepository extends Fake implements TaskRepository {}

class _UnusedNoteRepository extends Fake implements NoteRepository {}

class _UnusedReminderRepository extends Fake implements ReminderRepository {}

class _FakeGlobalSearchController extends GlobalSearchController {
  _FakeGlobalSearchController(this.searchResult, {this.taskAvailable = true})
    : super(
        tasks: TaskController(repository: _UnusedTaskRepository()),
        notes: NoteController(repository: _UnusedNoteRepository()),
        reminders: ReminderController(repository: _UnusedReminderRepository()),
      );

  final Future<GlobalSearchResults> Function(String query) searchResult;
  final bool taskAvailable;

  @override
  Future<GlobalSearchResults> search(String query) => searchResult(query);

  @override
  Future<Task?> findTaskById(String taskId) async =>
      taskAvailable && taskId == _task.id ? _task : null;

  @override
  Future<Note?> findNoteById(String noteId) async =>
      noteId == _note.id ? _note : null;

  @override
  Future<Reminder?> findReminderById(String reminderId) async =>
      reminderId == _reminder.id ? _reminder : null;
}

final _task = Task(
  id: 'task-1',
  title: 'Task result',
  description: 'Task detail',
  createdAt: DateTime(2026, 6, 1),
  isCompleted: false,
  priority: Priority.medium,
  repeatType: RepeatType.none,
);

final _note = Note(
  id: 'note-1',
  title: 'Note result',
  content: 'Note content',
  createdAt: DateTime(2026, 6, 2),
  isPinned: false,
);

final _reminder = Reminder(
  id: 'reminder-1',
  title: 'Reminder result',
  description: 'Reminder detail',
  scheduledAt: DateTime(2026, 6, 3, 10),
  type: ReminderType.task,
  isActive: true,
  createdAt: DateTime(2026, 6, 2),
);

GlobalSearchResults _results({
  List<Task> tasks = const [],
  List<Note> notes = const [],
  List<Reminder> reminders = const [],
}) => GlobalSearchResults(tasks: tasks, notes: notes, reminders: reminders);

Widget _app(
  Future<GlobalSearchResults> Function(String query) searchResult, {
  ThemeData? theme,
  bool taskAvailable = true,
}) {
  return ProviderScope(
    overrides: [
      globalSearchControllerProvider.overrideWithValue(
        _FakeGlobalSearchController(searchResult, taskAvailable: taskAvailable),
      ),
      categoriesProvider.overrideWith((ref) async => <Category>[]),
    ],
    child: MaterialApp(theme: theme, home: const GlobalSearchScreen()),
  );
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows initial and cleared query states', (tester) async {
    await tester.pumpWidget(
      _app((_) async => const GlobalSearchResults.empty()),
    );

    expect(find.text('Search everything'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'something');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a search term'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('debounces input and ignores results from an older query', (
    tester,
  ) async {
    final oldQuery = Completer<GlobalSearchResults>();
    final searchedQueries = <String>[];
    await tester.pumpWidget(
      _app((query) {
        searchedQueries.add(query);
        if (query == 'old') return oldQuery.future;
        return Future.value(
          _results(tasks: [_task.copyWith(title: 'New result')]),
        );
      }),
    );

    await tester.enterText(find.byType(TextField), 'old');
    await tester.pump(const Duration(milliseconds: 299));
    expect(searchedQueries, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(searchedQueries, ['old']);

    await tester.enterText(find.byType(TextField), 'new');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('New result'), findsOneWidget);

    oldQuery.complete(_results(tasks: [_task.copyWith(title: 'Old result')]));
    await tester.pumpAndSettle();
    expect(find.text('Old result'), findsNothing);
    expect(find.text('New result'), findsOneWidget);
  });

  testWidgets('shows grouped categories and result counts', (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        (_) async =>
            _results(tasks: [_task], notes: [_note], reminders: [_reminder]),
      ),
    );

    await _search(tester, 'result');

    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Task result'), findsOneWidget);
    expect(find.text('Note result'), findsOneWidget);
    expect(find.text('Reminder result'), findsOneWidget);
    expect(find.bySemanticsLabel('Tasks, 1 result'), findsOneWidget);
    semanticsHandle.dispose();
  });

  testWidgets('shows an explicit error state when searching fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app((_) async => throw StateError('database unavailable')),
    );

    await _search(tester, 'error');

    expect(find.text('Search failed'), findsOneWidget);
    expect(
      find.text('The search could not be completed. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('fits compact landscape and uses the active color scheme', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(812, 360);
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
    );

    await tester.pumpWidget(
      _app((_) async => const GlobalSearchResults.empty(), theme: theme),
    );
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(GlobalSearchScreen))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens the existing task detail screen', (tester) async {
    await tester.pumpWidget(_app((_) async => _results(tasks: [_task])));
    await _search(tester, 'task');
    await tester.tap(find.byKey(const ValueKey('global-search-task-task-1')));
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailScreen), findsOneWidget);
  });

  testWidgets('does not open a task that is no longer available', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app((_) async => _results(tasks: [_task]), taskAvailable: false),
    );
    await _search(tester, 'task');
    await tester.tap(find.byKey(const ValueKey('global-search-task-task-1')));
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailScreen), findsNothing);
    expect(find.text('This task is no longer available.'), findsOneWidget);
  });

  testWidgets('opens the existing note editor', (tester) async {
    await tester.pumpWidget(_app((_) async => _results(notes: [_note])));
    await _search(tester, 'note');
    await tester.tap(find.byKey(const ValueKey('global-search-note-note-1')));
    await tester.pumpAndSettle();

    expect(find.byType(CreateNoteScreen), findsOneWidget);
  });

  testWidgets('opens the existing reminder editor', (tester) async {
    await tester.pumpWidget(
      _app((_) async => _results(reminders: [_reminder])),
    );
    await _search(tester, 'reminder');
    await tester.tap(
      find.byKey(const ValueKey('global-search-reminder-reminder-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CreateReminderScreen), findsOneWidget);
  });
}
