import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/widgets/reminder_item.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

Reminder _makeReminder({
  String id = 'rem-1',
  String title = 'Dentist Appointment',
  String? description = 'Bring insurance card',
  DateTime? scheduledAt,
  ReminderType type = ReminderType.task,
  bool isActive = true,
  String? relatedItemId,
}) {
  return Reminder(
    id: id,
    title: title,
    description: description,
    scheduledAt: scheduledAt ?? DateTime(2026, 9, 12, 14, 30),
    type: type,
    isActive: isActive,
    createdAt: DateTime(2026, 9, 1, 10, 0),
    relatedItemId: relatedItemId,
  );
}

Widget _buildSubject(
  Reminder reminder, {
  VoidCallback? onTap,
  VoidCallback? onDelete,
  ValueChanged<bool>? onToggleActive,
  VoidCallback? onTapRelatedItem,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: ReminderItem(
        reminder: reminder,
        onTap: onTap,
        onDelete: onDelete,
        onToggleActive: onToggleActive,
        onTapRelatedItem: onTapRelatedItem,
      ),
    ),
  );
}

void main() {
  group('ReminderItem', () {
    testWidgets('Spanish reminder labels preserve user title', (tester) async {
      await tester.pumpWidget(
        _buildSubject(
          _makeReminder(title: 'User title', type: ReminderType.note),
          locale: const Locale('es'),
          onDelete: () {},
        ),
      );
      expect(find.text('User title'), findsOneWidget);
      expect(find.text('NOTA'), findsOneWidget);
      expect(
        find.byTooltip('Eliminar recordatorio User title'),
        findsOneWidget,
      );
    });
    testWidgets('renders title, description, and type badge', (tester) async {
      final reminder = _makeReminder(
        title: 'Call Doctor',
        description: 'Ask for prescription',
        type: ReminderType.note,
      );
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.text('Call Doctor'), findsOneWidget);
      expect(find.text('Ask for prescription'), findsOneWidget);
      expect(find.text('NOTE'), findsOneWidget);
    });

    testWidgets('renders scheduled date and time', (tester) async {
      final reminder = _makeReminder(
        scheduledAt: DateTime(2026, 9, 12, 14, 30),
      );
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.textContaining('2:30 PM'), findsOneWidget);
    });

    testWidgets('switch is ON when reminder isActive is true', (tester) async {
      final reminder = _makeReminder(isActive: true);
      await tester.pumpWidget(_buildSubject(reminder));

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isTrue);
    });

    testWidgets('switch is OFF when reminder isActive is false', (
      tester,
    ) async {
      final reminder = _makeReminder(isActive: false);
      await tester.pumpWidget(_buildSubject(reminder));

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isFalse);
    });

    testWidgets(
      'calls onToggleActive(false) when toggling active switch to OFF',
      (tester) async {
        bool? toggledValue;
        final reminder = _makeReminder(isActive: true);
        await tester.pumpWidget(
          _buildSubject(reminder, onToggleActive: (val) => toggledValue = val),
        );

        await tester.tap(find.byType(Switch));
        await tester.pump();

        expect(toggledValue, isFalse);
      },
    );

    testWidgets(
      'calls onToggleActive(true) when toggling inactive switch to ON',
      (tester) async {
        bool? toggledValue;
        final reminder = _makeReminder(isActive: false);
        await tester.pumpWidget(
          _buildSubject(reminder, onToggleActive: (val) => toggledValue = val),
        );

        await tester.tap(find.byType(Switch));
        await tester.pump();

        expect(toggledValue, isTrue);
      },
    );

    testWidgets('calls onDelete when tapping delete icon button', (
      tester,
    ) async {
      bool deleteCalled = false;
      final reminder = _makeReminder();
      await tester.pumpWidget(
        _buildSubject(reminder, onDelete: () => deleteCalled = true),
      );

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      expect(deleteCalled, isTrue);
    });

    testWidgets('calls onTap when tapping card body', (tester) async {
      bool tapCalled = false;
      final reminder = _makeReminder();
      await tester.pumpWidget(
        _buildSubject(reminder, onTap: () => tapCalled = true),
      );

      await tester.tap(find.byType(Card));
      await tester.pump();

      expect(tapCalled, isTrue);
    });

    testWidgets('provides accessible semantics and tooltips', (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      final reminder = _makeReminder(title: 'Water Plants', isActive: true);
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.byTooltip('Delete reminder Water Plants'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Deactivate reminder Water Plants'),
        findsOneWidget,
      );
      semanticsHandle.dispose();
    });
  });

  group('ReminderItem relatedItemId badge', () {
    testWidgets('displays "Related" badge when relatedItemId is present', (
      tester,
    ) async {
      final reminder = _makeReminder(
        title: 'Task Reminder',
        relatedItemId: 'task-123',
      );
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.text('Related'), findsOneWidget);
    });

    testWidgets('does not display "Related" badge when relatedItemId is null', (
      tester,
    ) async {
      final reminder = _makeReminder(
        title: 'Standalone Reminder',
        relatedItemId: null,
      );
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.text('Related'), findsNothing);
    });

    testWidgets(
      'calls onTapRelatedItem callback when "Related" badge is tapped',
      (tester) async {
        var callbackCalled = false;
        final reminder = _makeReminder(
          title: 'Linked Reminder',
          relatedItemId: 'note-456',
        );
        await tester.pumpWidget(
          _buildSubject(
            reminder,
            onTapRelatedItem: () {
              callbackCalled = true;
            },
          ),
        );

        await tester.tap(find.text('Related'));
        await tester.pump();

        expect(callbackCalled, isTrue);
      },
    );

    testWidgets('related action has a descriptive 48-pixel semantic target', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      await tester.pumpWidget(
        _buildSubject(
          _makeReminder(relatedItemId: 'task-789'),
          onTapRelatedItem: () {},
        ),
      );

      final relatedAction = find.bySemanticsLabel('Open related item');
      final data = tester.getSemantics(relatedAction).getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
      expect(tester.getSize(relatedAction).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(relatedAction).height, greaterThanOrEqualTo(48));
      semanticsHandle.dispose();
    });

    testWidgets('displays both type and related badges when applicable', (
      tester,
    ) async {
      final reminder = _makeReminder(
        title: 'Multi-badge Reminder',
        type: ReminderType.note,
        relatedItemId: 'task-789',
      );
      await tester.pumpWidget(_buildSubject(reminder));

      expect(find.text('NOTE'), findsOneWidget);
      expect(find.text('Related'), findsOneWidget);
    });
  });
}
