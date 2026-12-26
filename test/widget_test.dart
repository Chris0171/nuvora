// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_controller.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/repositories/task_repository.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/services/permission_service.dart';

import 'support/noop_insights_snapshot_controller.dart';
import 'support/empty_note_repository.dart';

class _SettingsRepository implements SettingsRepository {
  @override
  Future<UserSettings> getSettings() async =>
      const UserSettings(hasCompletedOnboarding: true);

  @override
  Future<void> saveSettings(UserSettings settings) async {}
}

class _TaskRepository extends Fake implements TaskRepository {
  final tasks = <Task>[];

  @override
  Future<List<Task>> getTasks() async => List.of(tasks);

  @override
  Future<List<Task>> getActiveTasks() async => List.of(tasks);

  @override
  Future<List<Task>> getArchivedTasks() async => [];

  @override
  Future<void> createTask(Task task, {int? expectedDataGeneration}) async =>
      tasks.add(task);
}

void main() {
  testWidgets('Tasks flow smoke test', (WidgetTester tester) async {
    final title = 'Comprar pan ${DateTime.now().microsecondsSinceEpoch}';

    final tasks = _TaskRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_SettingsRepository()),
          noteControllerProvider.overrideWithValue(
            NoteController(repository: EmptyNoteRepository()),
          ),
          insightsSnapshotControllerProvider.overrideWithValue(
            NoopInsightsSnapshotController(),
          ),
          taskControllerProvider.overrideWithValue(
            TaskController(repository: tasks),
          ),
          categoriesProvider.overrideWith((ref) async => []),
          notesProvider.overrideWith((ref) async => []),
          activeNotesProvider.overrideWith((ref) async => []),
          archivedNotesProvider.overrideWith((ref) async => []),
          allNotesProvider.overrideWith((ref) async => []),
          remindersProvider.overrideWith((ref) async => []),
          notificationPermissionProvider.overrideWith(
            (ref) => Completer<NotificationPermissionStatus>().future,
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('navigation-destination-Tasks')),
    );
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('Tasks'), findsNWidgets(2));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, title);
    final createTaskButton = find.text('Create Task');
    await tester.ensureVisible(createTaskButton);
    await tester.tap(createTaskButton);

    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text(title), findsOneWidget);
  });
}
