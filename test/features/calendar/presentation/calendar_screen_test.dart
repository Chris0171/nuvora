import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/calendar/presentation/screens/calendar_screen.dart';

Widget _app({
  DateTime? initialDate,
  DateTime Function()? clock,
  Brightness brightness = Brightness.light,
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.dark()
      : AppTheme.light();
  return MaterialApp(
    theme: theme,
    home: CalendarScreen(initialDate: initialDate, clock: clock),
  );
}

String _selectedDateLabel(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('calendar-selected-date-label')))
    .data!;

void main() {
  testWidgets(
    'renders a six-week month grid and highlights today and selection',
    (tester) async {
      final today = DateTime(2026, 6, 15);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(initialDate: today, clock: () => today));
      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('June 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-month-grid')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-date-2026-6-15')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selecting dates updates month and remains consistent across views',
    (tester) async {
      await tester.pumpWidget(
        _app(
          initialDate: DateTime(2026, 6, 15),
          clock: () => DateTime(2026, 8, 20),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('calendar-date-2026-6-17')));
      await tester.pumpAndSettle();
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-week-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-day-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));

      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-month-view')), findsOneWidget);
      expect(_selectedDateLabel(tester), contains('June 17, 2026'));
    },
  );

  testWidgets('period controls navigate by month, week and day', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        initialDate: DateTime(2026, 6, 15),
        clock: () => DateTime(2026, 8, 20),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(find.text('July 15, 2026'), findsNothing);
    expect(find.text('July 2026'), findsOneWidget);
    expect(_selectedDateLabel(tester), contains('July 15, 2026'));

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('July 22, 2026'));

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-previous')));
    await tester.pumpAndSettle();
    expect(_selectedDateLabel(tester), contains('July 21, 2026'));
  });

  testWidgets('Today returns to the injected current date', (tester) async {
    final today = DateTime(2026, 8, 20);
    await tester.pumpWidget(
      _app(initialDate: DateTime(2026, 6, 15), clock: () => today),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-today')));
    await tester.pumpAndSettle();

    expect(find.text('August 2026'), findsOneWidget);
    expect(_selectedDateLabel(tester), contains('August 20, 2026'));
  });

  testWidgets('renders in light and dark themes', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        _app(initialDate: DateTime(2026, 6, 15), brightness: brightness),
      );
      await tester.pumpAndSettle();
      expect(find.text('Calendar'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(CalendarScreen))).brightness,
        brightness,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
