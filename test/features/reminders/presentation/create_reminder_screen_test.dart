import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

class _FakeReminderRepository implements ReminderRepository {
  final List<Reminder> reminders;
  Reminder? lastCreatedReminder;
  Reminder? lastUpdatedReminder;

  _FakeReminderRepository(this.reminders);

  @override
  Future<void> createReminder(
    Reminder reminder, {
    int? expectedDataGeneration,
  }) async {
    lastCreatedReminder = reminder;
    reminders.add(reminder);
  }

  @override
  Future<void> deleteReminder(
    String reminderId, {
    int dataGeneration = 0,
  }) async {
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
  Future<List<Reminder>> searchReminders(String query) async =>
      List.unmodifiable(reminders);

  @override
  Future<void> setReminderActive({
    required String reminderId,
    required bool isActive,
    int dataGeneration = 0,
  }) async {
    final idx = reminders.indexWhere((r) => r.id == reminderId);
    if (idx != -1) {
      reminders[idx] = reminders[idx].copyWith(isActive: isActive);
    }
  }

  @override
  Future<void> updateReminder(Reminder reminder) async {
    lastUpdatedReminder = reminder;
    final idx = reminders.indexWhere((r) => r.id == reminder.id);
    if (idx != -1) {
      reminders[idx] = reminder;
    }
  }

  @override
  Future<List<Reminder>> getRemindersByRelatedItemId(
    String relatedItemId,
  ) async {
    return reminders.where((r) => r.relatedItemId == relatedItemId).toList();
  }
}

Widget _buildSubject({
  required _FakeReminderRepository fakeRepository,
  Reminder? initialReminder,
  String? relatedItemId,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ProviderScope(
      overrides: [
        reminderRepositoryProvider.overrideWithValue(fakeRepository),
        reminderNotificationSchedulerProvider.overrideWithValue(
          ReminderNotificationScheduler(
            repository: fakeRepository,
            dataSource: SQLiteReminderDataSource(),
            notifications: NotificationService(),
            permissions: PermissionService(),
            platform: TargetPlatform.fuchsia,
          ),
        ),
      ],
      child: CreateReminderScreen(
        initialReminder: initialReminder,
        relatedItemId: relatedItemId,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const timeZoneChannel = MethodChannel('nuvora/timezone');
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timeZoneChannel, (_) async => 'UTC');
  });
  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timeZoneChannel, null);
  });
  group('CreateReminderScreen', () {
    testWidgets('Spanish reminder form localizes validation', (tester) async {
      await tester.pumpWidget(
        _buildSubject(
          fakeRepository: _FakeReminderRepository([]),
          locale: const Locale('es'),
        ),
      );
      expect(find.text('Crear recordatorio'), findsWidgets);
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(find.text('El título es obligatorio'), findsOneWidget);
    });
    testWidgets('renders all form fields', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));
      await tester.pumpAndSettle(); // Ensure layout is complete

      expect(find.text('Title'), findsWidgets);
      expect(find.text('Description'), findsWidgets);
      expect(find.text('Date'), findsWidgets);
      expect(find.text('Time'), findsWidgets);
      expect(find.text('Type'), findsWidgets);
      expect(find.text('Status'), findsWidgets);
    });

    testWidgets('validates title is required', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      // Scroll to button
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Title is required'), findsOneWidget);
    });

    testWidgets('saves reminder with title only', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, 'Test Reminder');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder, isNotNull);
      expect(repo.lastCreatedReminder!.title, 'Test Reminder');
      expect(repo.lastCreatedReminder!.description, isNull);
    });

    testWidgets('saves reminder with title and description', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, 'Test Reminder');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Test Description',
      );
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder!.title, 'Test Reminder');
      expect(repo.lastCreatedReminder!.description, 'Test Description');
    });

    testWidgets('trims title and description', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, '  Test  ');
      await tester.enterText(find.byType(TextFormField).at(1), '  Desc  ');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder!.title, 'Test');
      expect(repo.lastCreatedReminder!.description, 'Desc');
    });

    testWidgets('has correct default values', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, 'Test Reminder');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder!.type, ReminderType.task);
      expect(repo.lastCreatedReminder!.isActive, true);
    });

    testWidgets('combines date and time into scheduledAt', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, 'Test Reminder');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      final reminder = repo.lastCreatedReminder;
      expect(reminder!.scheduledAt, isNotNull);
      expect(reminder.scheduledAt.year, greaterThan(2000));
      expect(reminder.scheduledAt.month, inInclusiveRange(1, 12));
      expect(reminder.scheduledAt.day, inInclusiveRange(1, 31));
      expect(reminder.scheduledAt.hour, inInclusiveRange(0, 23));
      expect(reminder.scheduledAt.minute, inInclusiveRange(0, 59));
    });

    testWidgets('can toggle active state', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(find.byType(TextFormField).first, 'Test Reminder');

      // Scroll to and tap switch
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // Scroll to and tap button
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder!.isActive, false);
    });

    testWidgets('type selector has task and note options', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      expect(find.text('Task'), findsOneWidget);
      expect(find.text('Note'), findsOneWidget);
    });

    testWidgets('edit mode preloads existing reminder data', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Existing Reminder',
        description: 'Existing Description',
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.note,
        isActive: false,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      expect(find.text('Edit Reminder'), findsOneWidget);
      expect(find.text('Existing Reminder'), findsOneWidget);
      expect(find.text('Existing Description'), findsOneWidget);
    });

    testWidgets('edit mode shows delete button', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Existing Reminder',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('create mode does not show delete button', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('button shows "Update Reminder" in edit mode', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Existing',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      expect(find.text('Update Reminder'), findsOneWidget);
      expect(find.text('Create Reminder'), findsNothing);
    });

    testWidgets('updates existing reminder', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Old Title',
        description: 'Old Description',
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      // Clear and change title
      await tester.enterText(find.byType(TextFormField).first, 'New Title');

      // Change description
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'New Description',
      );

      // Scroll to and tap button
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedReminder, isNotNull);
      expect(repo.lastUpdatedReminder!.id, 'test-id');
      expect(repo.lastUpdatedReminder!.title, 'New Title');
      expect(repo.lastUpdatedReminder!.description, 'New Description');
    });

    testWidgets('clears a reminder description when editing', (tester) async {
      final existingReminder = Reminder(
        id: 'clear-description',
        title: 'Test',
        description: 'Old description',
        scheduledAt: DateTime.now().add(const Duration(days: 1)),
        type: ReminderType.task,
        isActive: true,
        createdAt: DateTime.now(),
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );
      await tester.enterText(find.byType(TextFormField).at(1), '');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(repo.lastUpdatedReminder!.description, isNull);
    });

    testWidgets('preserves reminder id when updating', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'original-id',
        title: 'Test',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      // Tap update button
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedReminder!.id, 'original-id');
    });

    testWidgets('delete button triggers confirmation dialog', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'To Delete',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Delete Reminder'), findsOneWidget);
      expect(
        find.text('Are you sure you want to delete this reminder?'),
        findsOneWidget,
      );
    });

    testWidgets('delete cancels when user taps Cancel', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'To Delete',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Reminder should still be there
      expect(repo.reminders.length, 1);
    });

    testWidgets('delete removes reminder when user confirms', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'To Delete',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Reminder should be deleted
      expect(repo.reminders.length, 0);
    });

    testWidgets('toggles reminder type in edit mode', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Test',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      // Select Note type by tapping text
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();

      // Update
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedReminder!.type, ReminderType.note);
    });

    testWidgets('toggles reminder active status in edit mode', (tester) async {
      final now = DateTime.now();
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Test',
        description: null,
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: now,
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      // Toggle off
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // Update
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedReminder!.isActive, false);
    });
  });

  group('relatedItemId (Task/Note integration)', () {
    testWidgets('creates reminder with relatedItemId when provided', (
      tester,
    ) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, relatedItemId: 'task-123'),
      );

      // Fill in form
      await tester.enterText(
        find.byType(TextFormField).first,
        'Reminder for task',
      );
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder, isNotNull);
      expect(repo.lastCreatedReminder!.relatedItemId, 'task-123');
    });

    testWidgets('edit mode preserves relatedItemId', (tester) async {
      final existingReminder = Reminder(
        id: 'test-id',
        title: 'Related Task Reminder',
        description: 'Original description',
        scheduledAt: DateTime(2025, 12, 25, 14, 30),
        type: ReminderType.task,
        isActive: true,
        createdAt: DateTime.now(),
        relatedItemId: 'task-456',
      );
      final repo = _FakeReminderRepository([existingReminder]);
      await tester.pumpWidget(
        _buildSubject(fakeRepository: repo, initialReminder: existingReminder),
      );

      // Verify relatedItemId is loaded (not directly visible, but check on update)
      await tester.ensureVisible(find.byType(TextFormField).first);
      await tester.enterText(find.byType(TextFormField).first, 'Updated title');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedReminder, isNotNull);
      expect(repo.lastUpdatedReminder!.relatedItemId, 'task-456');
    });

    testWidgets('relatedItemId is optional when creating', (tester) async {
      final repo = _FakeReminderRepository([]);
      await tester.pumpWidget(_buildSubject(fakeRepository: repo));

      await tester.enterText(
        find.byType(TextFormField).first,
        'Standalone reminder',
      );
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastCreatedReminder, isNotNull);
      expect(repo.lastCreatedReminder!.relatedItemId, isNull);
    });
  });
}
