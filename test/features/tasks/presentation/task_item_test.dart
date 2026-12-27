import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/widgets/task_item.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

Task _makeTask({
  String id = 'tid',
  String title = 'Test Task',
  String? description,
  bool isCompleted = false,
  RepeatType repeatType = RepeatType.none,
}) => Task(
  id: id,
  title: title,
  description: description,
  createdAt: DateTime(2026, 6, 14),
  isCompleted: isCompleted,
  priority: Priority.medium,
  repeatType: repeatType,
);

Widget _buildSubject(
  Task task, {
  VoidCallback? onTap,
  VoidCallback? onDelete,
  ValueChanged<bool>? onToggleArchived,
  ValueChanged<bool>? onToggleCompleted,
  Locale locale = const Locale('en'),
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: TaskItem(
      task: task,
      onTap: onTap,
      onDelete: onDelete,
      onToggleArchived: onToggleArchived,
      onToggleCompleted: onToggleCompleted,
    ),
  ),
);

void main() {
  group('TaskItem', () {
    testWidgets('localizes actions without translating the task title', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildSubject(
          _makeTask(title: 'Buy groceries', repeatType: RepeatType.weekly),
          locale: const Locale('es'),
        ),
      );
      expect(find.text('Buy groceries'), findsOneWidget);
      expect(find.text('SEMANALMENTE'), findsOneWidget);
      expect(find.byTooltip('Eliminar tarea Buy groceries'), findsOneWidget);
    });
    testWidgets('renders task title', (tester) async {
      await tester.pumpWidget(_buildSubject(_makeTask(title: 'Buy groceries')));
      expect(find.text('Buy groceries'), findsOneWidget);
    });

    testWidgets('renders description when present', (tester) async {
      await tester.pumpWidget(
        _buildSubject(_makeTask(description: 'Milk, eggs, bread')),
      );
      expect(find.text('Milk, eggs, bread'), findsOneWidget);
    });

    testWidgets('does not render description when null', (tester) async {
      await tester.pumpWidget(_buildSubject(_makeTask(description: null)));
      // Only the title Text should exist inside our custom widget.
      // find.descendant scopes the search to TaskItem's subtree.
      expect(
        find.descendant(of: find.byType(TaskItem), matching: find.byType(Text)),
        findsOneWidget,
      );
    });

    testWidgets('checkbox is checked when task is completed', (tester) async {
      await tester.pumpWidget(_buildSubject(_makeTask(isCompleted: true)));
      final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(checkbox.value, isTrue);
    });

    testWidgets('checkbox is unchecked when task is not completed', (
      tester,
    ) async {
      await tester.pumpWidget(_buildSubject(_makeTask(isCompleted: false)));
      final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(checkbox.value, isFalse);
    });

    testWidgets(
      'calls onToggleCompleted(true) when tapping unchecked checkbox',
      (tester) async {
        bool? received;
        await tester.pumpWidget(
          _buildSubject(
            _makeTask(isCompleted: false),
            onToggleCompleted: (v) => received = v,
          ),
        );
        await tester.tap(find.byType(Checkbox));
        await tester.pump();
        expect(received, isTrue);
      },
    );

    testWidgets(
      'calls onToggleCompleted(false) when tapping checked checkbox',
      (tester) async {
        bool? received;
        await tester.pumpWidget(
          _buildSubject(
            _makeTask(isCompleted: true),
            onToggleCompleted: (v) => received = v,
          ),
        );
        await tester.tap(find.byType(Checkbox));
        await tester.pump();
        expect(received, isFalse);
      },
    );

    testWidgets('calls onDelete when delete icon button tapped', (
      tester,
    ) async {
      bool called = false;
      await tester.pumpWidget(
        _buildSubject(_makeTask(), onDelete: () => called = true),
      );
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(called, isTrue);
    });

    testWidgets('calls onTap when tile body tapped', (tester) async {
      bool called = false;
      await tester.pumpWidget(
        _buildSubject(_makeTask(), onTap: () => called = true),
      );
      await tester.tap(find.byType(Card));
      await tester.pump();
      expect(called, isTrue);
    });

    testWidgets('delete button is visible', (tester) async {
      await tester.pumpWidget(_buildSubject(_makeTask()));
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('does not show repeat badge when repeat is none', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildSubject(_makeTask(repeatType: RepeatType.none)),
      );
      expect(find.text('DAILY'), findsNothing);
      expect(find.text('WEEKLY'), findsNothing);
      expect(find.text('MONTHLY'), findsNothing);
    });

    testWidgets('shows repeat badge label when repeat is set', (tester) async {
      await tester.pumpWidget(
        _buildSubject(_makeTask(repeatType: RepeatType.weekly)),
      );
      expect(find.text('WEEKLY'), findsOneWidget);
    });

    testWidgets('calls onToggleArchived(true) when tapping archive icon', (
      tester,
    ) async {
      bool? received;
      await tester.pumpWidget(
        _buildSubject(
          _makeTask(),
          onToggleArchived: (value) => received = value,
        ),
      );

      await tester.tap(find.byIcon(Icons.archive_outlined));
      await tester.pump();

      expect(received, isTrue);
    });

    testWidgets('shows archive action semantics/tooltip labels', (
      tester,
    ) async {
      await tester.pumpWidget(_buildSubject(_makeTask()));
      expect(find.byTooltip('Archive task Test Task'), findsOneWidget);

      await tester.pumpWidget(
        _buildSubject(_makeTask().copyWith(archived: true)),
      );
      expect(find.byTooltip('Unarchive task Test Task'), findsOneWidget);
    });
  });
}
