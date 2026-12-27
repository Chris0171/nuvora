import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_controller.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/reminders/presentation/screens/calendar_screen.dart';
import 'package:nuvora/features/reminders/presentation/widgets/reminder_item.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class _FakeReminderRepository implements ReminderRepository {
  final List<Reminder> reminders;
  bool throwDelete;
  bool throwActivation;
  String? lastDeletedId;
  ({String reminderId, bool isActive})? lastActivation;

  _FakeReminderRepository(
    this.reminders, {
    this.throwDelete = false,
    this.throwActivation = false,
  });

  @override
  Future<void> createReminder(
    Reminder reminder, {
    int? expectedDataGeneration,
  }) async {}

  @override
  Future<void> deleteReminder(
    String reminderId, {
    int dataGeneration = 0,
  }) async {
    if (throwDelete) throw Exception('Failed to delete reminder');
    lastDeletedId = reminderId;
    reminders.removeWhere((r) => r.id == reminderId);
  }

  @override
  Future<Reminder?> getReminderById(String reminderId) async {
    return reminders.where((r) => r.id == reminderId).firstOrNull;
  }

  @override
  Future<List<Reminder>> getReminders({DateTime? from, DateTime? to}) async {
    return List.unmodifiable(reminders);
  }

  @override
  Future<List<Reminder>> searchReminders(String query) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return const [];
    return reminders
        .where(
          (reminder) =>
              reminder.deletedAt == null &&
              (reminder.title.toLowerCase().contains(term) ||
                  (reminder.description?.toLowerCase().contains(term) ??
                      false)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
    int dataGeneration = 0,
  }) async {
    if (throwActivation) throw Exception('Failed to update active state');
    lastActivation = (reminderId: reminderId, isActive: isActive);
    final idx = reminders.indexWhere((r) => r.id == reminderId);
    if (idx != -1) {
      reminders[idx] = reminders[idx].copyWith(isActive: isActive);
    }
  }

  @override
  Future<void> updateReminder(Reminder reminder) async {}

  @override
  Future<List<Reminder>> getRemindersByRelatedItemId(
    String relatedItemId,
  ) async {
    return reminders.where((r) => r.relatedItemId == relatedItemId).toList();
  }
}

Reminder _makeReminder({
  String id = 'rem-1',
  String title = 'Buy Medication',
  String? description,
  DateTime? scheduledAt,
  bool isActive = true,
  ReminderType type = ReminderType.task,
  String? relatedItemId,
}) {
  return Reminder(
    id: id,
    title: title,
    description: description,
    scheduledAt: scheduledAt ?? DateTime(2026, 9, 10, 9, 0),
    type: type,
    isActive: isActive,
    createdAt: DateTime(2026, 9, 1, 8, 0),
    relatedItemId: relatedItemId,
  );
}

Future<void> _selectDropdownOption(
  WidgetTester tester,
  String fieldKey,
  String option,
) async {
  await tester.tap(find.byKey(ValueKey(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Widget _buildSubject({
  required ReminderController controller,
  required List<Reminder> reminders,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      reminderControllerProvider.overrideWithValue(controller),
      remindersProvider.overrideWith((_) => Future.value(reminders)),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const RemindersScreen(),
    ),
  );
}

Widget _buildLiveSubject({required ReminderController controller}) {
  return ProviderScope(
    overrides: [reminderControllerProvider.overrideWithValue(controller)],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RemindersScreen(),
    ),
  );
}

Widget _buildLoading() {
  return ProviderScope(
    overrides: [
      remindersProvider.overrideWith((_) => Completer<List<Reminder>>().future),
    ],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RemindersScreen(),
    ),
  );
}

Widget _buildError(Object err) {
  return ProviderScope(
    overrides: [remindersProvider.overrideWith((_) => Future.error(err))],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RemindersScreen(),
    ),
  );
}

void main() {
  group('RemindersScreen / CalendarScreen', () {
    testWidgets('Spanish reminders localize the list and filters', (
      tester,
    ) async {
      final reminders = [_makeReminder(title: 'User title')];
      await tester.pumpWidget(
        _buildSubject(
          controller: ReminderController(
            repository: _FakeReminderRepository(reminders),
          ),
          reminders: reminders,
          locale: const Locale('es'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recordatorios'), findsOneWidget);
      expect(find.text('User title'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reminders-open-filters')));
      await tester.pumpAndSettle();
      expect(find.text('Filtrar recordatorios'), findsOneWidget);
    });
    testWidgets('shows loading state while fetching reminders', (tester) async {
      await tester.pumpWidget(_buildLoading());
      await tester.pump();

      expect(find.text('Loading reminders...'), findsOneWidget);
    });

    testWidgets('shows empty state when no reminders exist', (tester) async {
      final repo = _FakeReminderRepository([]);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(
        _buildSubject(controller: controller, reminders: []),
      );
      await tester.pumpAndSettle();

      expect(find.text('No reminders yet'), findsOneWidget);
      expect(find.text('No reminders scheduled'), findsOneWidget);
    });

    testWidgets('renders list of reminders and count in header', (
      tester,
    ) async {
      final items = [
        _makeReminder(id: '1', title: 'Morning Exercise', isActive: true),
        _makeReminder(id: '2', title: 'Team Meeting', isActive: true),
        _makeReminder(id: '3', title: 'Evening Walk', isActive: false),
      ];
      final repo = _FakeReminderRepository(items);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(
        _buildSubject(controller: controller, reminders: items),
      );
      await tester.pumpAndSettle();

      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('3 total'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Morning Exercise'), findsOneWidget);
      expect(find.text('Team Meeting'), findsOneWidget);
      expect(find.text('Evening Walk'), findsOneWidget);
      expect(find.byType(ReminderItem), findsNWidgets(3));
    });

    testWidgets('combines status, date, and type filters without mutations', (
      tester,
    ) async {
      final now = DateTime.now();
      final items = [
        _makeReminder(
          id: 'active-task-past',
          title: 'Active task past',
          scheduledAt: now.subtract(const Duration(hours: 1)),
          isActive: true,
          type: ReminderType.task,
        ),
        _makeReminder(
          id: 'inactive-note-past',
          title: 'Inactive note past',
          scheduledAt: now.subtract(const Duration(hours: 2)),
          isActive: false,
          type: ReminderType.note,
          relatedItemId: 'note-related',
        ),
        _makeReminder(
          id: 'inactive-task-future',
          title: 'Inactive task future',
          scheduledAt: now.add(const Duration(days: 1)),
          isActive: false,
          type: ReminderType.task,
          relatedItemId: 'task-related',
        ),
        _makeReminder(
          id: 'active-note-past',
          title: 'Active note past',
          scheduledAt: now.subtract(const Duration(minutes: 5)),
          isActive: true,
          type: ReminderType.note,
          relatedItemId: 'note-related-2',
        ),
      ];
      final repo = _FakeReminderRepository(items);
      var notificationSyncCount = 0;
      final controller = ReminderController(
        repository: repo,
        synchronizeNotifications: () async {
          notificationSyncCount++;
        },
      );

      await tester.pumpWidget(
        _buildSubject(controller: controller, reminders: items),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('reminders-open-filters')),
      );
      await tester.tap(find.byKey(const ValueKey('reminders-open-filters')));
      await tester.pumpAndSettle();

      await _selectDropdownOption(tester, 'reminder-filter-status', 'Inactive');
      await _selectDropdownOption(tester, 'reminder-filter-date', 'Past due');
      await _selectDropdownOption(tester, 'reminder-filter-type', 'Note');
      await tester.tap(find.byKey(const ValueKey('reminder-filter-apply')));
      await tester.pumpAndSettle();

      expect(find.text('Inactive note past'), findsOneWidget);
      expect(find.text('Active task past'), findsNothing);
      expect(find.text('Inactive task future'), findsNothing);
      expect(find.text('Active note past'), findsNothing);
      expect(find.text('Filters (3)'), findsOneWidget);
      expect(repo.lastActivation, isNull);
      expect(notificationSyncCount, 0);

      await tester.tap(find.byKey(const ValueKey('reminders-open-filters')));
      await tester.pumpAndSettle();
      await _selectDropdownOption(tester, 'reminder-filter-status', 'All');
      await tester.tap(find.byKey(const ValueKey('reminder-filter-apply')));
      await tester.pumpAndSettle();

      expect(find.text('Active note past'), findsOneWidget);
      expect(find.text('Inactive note past'), findsOneWidget);
      expect(find.text('Active task past'), findsNothing);
      expect(find.text('Filters (2)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reminders-clear-filters')));
      await tester.pumpAndSettle();

      expect(find.text('Active task past'), findsOneWidget);
      expect(find.text('Inactive task future'), findsOneWidget);
      expect(find.text('Clear all'), findsNothing);
      expect(repo.lastActivation, isNull);
      expect(notificationSyncCount, 0);
    });

    testWidgets('distinguishes no matches from no registered reminders', (
      tester,
    ) async {
      final reminders = [
        _makeReminder(id: 'active', title: 'Only active', isActive: true),
      ];
      final controller = ReminderController(
        repository: _FakeReminderRepository(reminders),
      );

      await tester.pumpWidget(
        _buildSubject(controller: controller, reminders: reminders),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('reminders-open-filters')),
      );
      await tester.tap(find.byKey(const ValueKey('reminders-open-filters')));
      await tester.pumpAndSettle();
      await _selectDropdownOption(tester, 'reminder-filter-status', 'Inactive');
      await tester.tap(find.byKey(const ValueKey('reminder-filter-apply')));
      await tester.pumpAndSettle();

      expect(find.text('No matching reminders'), findsOneWidget);
      expect(find.text('No reminders yet'), findsNothing);
      expect(
        find.byKey(const ValueKey('reminders-clear-filters-empty')),
        findsOneWidget,
      );
    });

    testWidgets(
      'filter sheet adapts across mobile, tablet, and desktop sizes',
      (tester) async {
        final originalSize = tester.view.physicalSize;
        final originalDevicePixelRatio = tester.view.devicePixelRatio;
        addTearDown(() {
          tester.view.physicalSize = originalSize;
          tester.view.devicePixelRatio = originalDevicePixelRatio;
        });

        for (final size in [
          const Size(390, 844),
          const Size(800, 1024),
          const Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(
            _buildSubject(
              controller: ReminderController(
                repository: _FakeReminderRepository([]),
              ),
              reminders: const [],
            ),
          );
          await tester.pumpAndSettle();
          final screenError = tester.takeException();
          expect(
            screenError,
            isNull,
            reason: 'Screen overflow at $size: $screenError',
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('reminders-open-filters')),
          );
          await tester.tap(
            find.byKey(const ValueKey('reminders-open-filters')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Filter reminders'), findsOneWidget);
          final layoutError = tester.takeException();
          expect(
            layoutError,
            isNull,
            reason: 'Overflow at $size: $layoutError',
          );
          await tester.tap(find.byKey(const ValueKey('reminder-filter-apply')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'toggling switch activates or deactivates reminder via controller',
      (tester) async {
        final items = [
          _makeReminder(id: 'toggle-1', title: 'Review Code', isActive: true),
        ];
        final repo = _FakeReminderRepository(items);
        final controller = ReminderController(repository: repo);

        await tester.pumpWidget(_buildLiveSubject(controller: controller));
        await tester.pumpAndSettle();

        expect(find.text('Upcoming'), findsOneWidget);
        expect(find.text('Inactive'), findsNothing);

        // Tap Switch to deactivate
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        expect(repo.lastActivation?.reminderId, 'toggle-1');
        expect(repo.lastActivation?.isActive, isFalse);
        expect(find.text('Inactive'), findsOneWidget);
      },
    );

    testWidgets('deleting a reminder calls deleteReminder on controller', (
      tester,
    ) async {
      final items = [_makeReminder(id: 'del-1', title: 'Trash Task')];
      final repo = _FakeReminderRepository(items);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Trash Task'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(repo.lastDeletedId, 'del-1');
      expect(find.text('Trash Task'), findsNothing);
      expect(find.text('No reminders yet'), findsOneWidget);
    });

    testWidgets('shows error state with retry button when provider throws', (
      tester,
    ) async {
      await tester.pumpWidget(_buildError('Network error'));
      await tester.pumpAndSettle();

      expect(find.text('Error loading reminders'), findsOneWidget);
      expect(find.text('Please try again.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('shows snackbar when delete throws error', (tester) async {
      final items = [_makeReminder(id: 'del-err', title: 'Error Item')];
      final repo = _FakeReminderRepository(items, throwDelete: true);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Could not delete reminder'), findsOneWidget);
    });

    testWidgets('shows snackbar when toggle activation throws error', (
      tester,
    ) async {
      final items = [
        _makeReminder(id: 'act-err', title: 'Error Toggle', isActive: true),
      ];
      final repo = _FakeReminderRepository(items, throwActivation: true);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump();

      expect(find.text('Could not update reminder'), findsOneWidget);
    });
  });

  group('Related Item Integration', () {
    testWidgets('displays "Related" badge when reminder has relatedItemId', (
      tester,
    ) async {
      final items = [
        _makeReminder(
          id: '1',
          title: 'Task Reminder',
          relatedItemId: 'task-123',
          isActive: true,
        ),
      ];
      final repo = _FakeReminderRepository(items);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Related'), findsOneWidget);
    });

    testWidgets('does not display "Related" badge when relatedItemId is null', (
      tester,
    ) async {
      final items = [
        _makeReminder(
          id: '1',
          title: 'Standalone Reminder',
          relatedItemId: null,
          isActive: true,
        ),
      ];
      final repo = _FakeReminderRepository(items);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Related'), findsNothing);
    });

    testWidgets(
      'filters reminders by relatedItemId via getRemindersByRelatedItemId',
      (tester) async {
        final items = [
          _makeReminder(
            id: '1',
            title: 'Task 1 Reminder',
            relatedItemId: 'task-1',
            isActive: true,
          ),
          _makeReminder(
            id: '2',
            title: 'Task 2 Reminder',
            relatedItemId: 'task-2',
            isActive: true,
          ),
          _makeReminder(
            id: '3',
            title: 'Standalone',
            relatedItemId: null,
            isActive: true,
          ),
        ];
        final repo = _FakeReminderRepository(items);

        final taskOneReminders = await repo.getRemindersByRelatedItemId(
          'task-1',
        );
        expect(taskOneReminders, hasLength(1));
        expect(taskOneReminders.single.title, 'Task 1 Reminder');
      },
    );
  });

  group('Empty and Error States', () {
    testWidgets('displays empty state message with correct text', (
      tester,
    ) async {
      final repo = _FakeReminderRepository([]);
      final controller = ReminderController(repository: repo);

      await tester.pumpWidget(_buildLiveSubject(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('No reminders yet'), findsOneWidget);
      expect(find.text('No reminders scheduled'), findsOneWidget);
    });

    testWidgets('shows error state with retry option on load failure', (
      tester,
    ) async {
      await tester.pumpWidget(_buildError(Exception('Database error')));
      await tester.pumpAndSettle();

      expect(find.text('Error loading reminders'), findsOneWidget);
    });
  });
}
