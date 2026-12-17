import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/insights/presentation/screens/insights_screen.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Widget _app({
  required Future<List<Task>> Function() loadTasks,
  required Future<List<Note>> Function() loadNotes,
  Future<List<Reminder>> Function()? loadReminders,
}) {
  final reminderLoader = loadReminders ?? () async => <Reminder>[];
  return ProviderScope(
    overrides: [
      tasksProvider.overrideWith((ref) => loadTasks()),
      notesProvider.overrideWith((ref) => loadNotes()),
      remindersProvider.overrideWith((ref) => reminderLoader()),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const InsightsScreen()),
  );
}

void main() {
  testWidgets('keeps insights loading until task data is available', (
    tester,
  ) async {
    final tasks = Completer<List<Task>>();

    await tester.pumpWidget(
      _app(loadTasks: () => tasks.future, loadNotes: () async => []),
    );
    await tester.pump();

    expect(find.text('Loading insights...'), findsOneWidget);
    expect(find.text('Your productivity journey starts here'), findsNothing);

    tasks.complete([]);
    await tester.pumpAndSettle();

    expect(find.text('Your productivity journey starts here'), findsOneWidget);
  });

  testWidgets('waits for reminders before calculating insights', (
    tester,
  ) async {
    final reminders = Completer<List<Reminder>>();
    await tester.pumpWidget(
      _app(
        loadTasks: () async => [],
        loadNotes: () async => [],
        loadReminders: () => reminders.future,
      ),
    );
    await tester.pump();

    expect(find.text('Loading insights...'), findsOneWidget);

    reminders.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('Your productivity journey starts here'), findsOneWidget);
  });

  testWidgets('renders metrics computed from persisted module providers', (
    tester,
  ) async {
    final now = DateTime.now();
    final tasks = [
      Task(
        id: 'completed',
        title: 'Completed task',
        createdAt: now,
        updatedAt: now,
        isCompleted: true,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
      Task(
        id: 'pending',
        title: 'Pending task',
        createdAt: now,
        isCompleted: false,
        priority: Priority.medium,
        repeatType: RepeatType.none,
      ),
    ];
    final notes = [
      Note(
        id: 'note',
        title: 'Idea',
        content: 'A real note',
        createdAt: now,
        isPinned: false,
      ),
    ];
    final reminders = [
      Reminder(
        id: 'reminder',
        title: 'Review task',
        scheduledAt: now,
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      ),
    ];

    await tester.pumpWidget(
      _app(
        loadTasks: () async => tasks,
        loadNotes: () async => notes,
        loadReminders: () async => reminders,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsOneWidget);
    expect(find.text('12 / 100'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('shows a retryable error instead of empty insight data', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        loadTasks: () async => throw StateError('unavailable'),
        loadNotes: () async => [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load insights'), findsOneWidget);
    expect(find.text('Could not load tasks.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Your productivity journey starts here'), findsNothing);
  });
}
