// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/permission_service.dart';

class _Settings implements SettingsRepository {
  @override
  Future<UserSettings> getSettings() async => const UserSettings();

  @override
  Future<void> saveSettings(UserSettings value) async {}
}

class _Snapshots implements InsightsSnapshotRepository {
  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async => null;
  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async => [];
  @override
  Future<int> getDataGeneration() async => 0;
  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async => true;
}

void main() {
  testWidgets('refresh replaces data in IndexedStack destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var title = 'Old Task';
    var noteTitle = 'Old Note';
    List<Task> tasks() => [
      Task(
        id: title,
        title: title,
        createdAt: DateTime(2025),
        isCompleted: false,
        priority: Priority.high,
        repeatType: RepeatType.none,
      ),
    ];
    List<Note> notes() => [
      Note(
        id: noteTitle,
        title: noteTitle,
        content: 'Content',
        createdAt: DateTime(2025),
        isPinned: true,
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(_Settings()),
        insightsSnapshotRepositoryProvider.overrideWithValue(_Snapshots()),
        notificationPermissionProvider.overrideWith(
          (ref) async => NotificationPermissionStatus.unsupported,
        ),
        tasksProvider.overrideWith((ref) async => tasks()),
        activeTasksProvider.overrideWith((ref) async => tasks()),
        archivedTasksProvider.overrideWith((ref) async => <Task>[]),
        categoriesProvider.overrideWith((ref) async => <Category>[]),
        notesProvider.overrideWith((ref) async => notes()),
        activeNotesProvider.overrideWith((ref) async => notes()),
        unfilteredActiveNotesProvider.overrideWith((ref) async => notes()),
        allNotesProvider.overrideWith((ref) async => notes()),
        archivedNotesProvider.overrideWith((ref) async => <Note>[]),
        remindersProvider.overrideWith((ref) async => <Reminder>[]),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Consumer(
            builder: (context, ref, _) =>
                AppShell(key: ValueKey(ref.watch(restoreRevisionProvider))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder destination(String name) =>
        find.byKey(ValueKey('navigation-destination-$name'));
    await tester.tap(destination('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Old Task'), findsOneWidget);

    title = 'Restored Task';
    noteTitle = 'Restored Note';
    final refresh = container.read(restoreStateRefresherProvider)();
    await tester.pumpAndSettle();
    await refresh;
    await tester.tap(destination('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Old Task'), findsNothing);
    expect(find.text('Restored Task'), findsOneWidget);
    await tester.tap(destination('Notes'));
    await tester.pumpAndSettle();
    expect(find.text('Old Note'), findsNothing);
    expect(find.text('Restored Note'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
