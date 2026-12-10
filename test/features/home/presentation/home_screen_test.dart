import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/home/presentation/screens/home_screen.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Widget _app({
  required Future<List<Task>> Function() loadTasks,
  required Future<List<Note>> Function() loadNotes,
}) {
  return ProviderScope(
    overrides: [
      tasksProvider.overrideWith((ref) => loadTasks()),
      notesProvider.overrideWith((ref) => loadNotes()),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
  );
}

void main() {
  testWidgets('keeps dashboard loading until task data is available', (
    tester,
  ) async {
    final tasks = Completer<List<Task>>();

    await tester.pumpWidget(
      _app(loadTasks: () => tasks.future, loadNotes: () async => []),
    );
    await tester.pump();

    expect(find.text('Loading your dashboard...'), findsOneWidget);
    expect(find.text('No recent activity'), findsNothing);

    tasks.complete([]);
    await tester.pumpAndSettle();

    expect(find.text('No recent activity'), findsOneWidget);
  });

  testWidgets('shows a retryable error instead of empty dashboard data', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        loadTasks: () async => throw StateError('unavailable'),
        loadNotes: () async => [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load your dashboard'), findsOneWidget);
    expect(find.text('Could not load tasks.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No recent activity'), findsNothing);
  });
}
