import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/core/widgets/app_navigation_bar.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/category.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/services/permission_service.dart';

class _MemorySettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings();

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings value) async {
    settings = value;
  }
}

Widget _app() {
  return ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(_MemorySettingsRepository()),
      notificationPermissionProvider.overrideWith(
        (ref) async => NotificationPermissionStatus.unsupported,
      ),
      tasksProvider.overrideWith((ref) async => <Task>[]),
      activeTasksProvider.overrideWith((ref) async => <Task>[]),
      archivedTasksProvider.overrideWith((ref) async => <Task>[]),
      categoriesProvider.overrideWith((ref) async => <Category>[]),
      notesProvider.overrideWith((ref) async => <Note>[]),
      activeNotesProvider.overrideWith((ref) async => <Note>[]),
      archivedNotesProvider.overrideWith((ref) async => <Note>[]),
      remindersProvider.overrideWith((ref) async => <Reminder>[]),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const AppShell()),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

void main() {
  testWidgets('adapts navigation from mobile through tablet to desktop', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(
      AppResponsive.isMobile(tester.element(find.byType(AppShell))),
      isTrue,
    );
    expect(find.byType(AppNavigationBar), findsOneWidget);
    expect(find.byKey(const ValueKey('app-navigation-rail')), findsNothing);
    expect(
      tester
          .widget<AppNavigationBar>(find.byType(AppNavigationBar))
          .destinations
          .map((destination) => destination.label),
      ['Home', 'Tasks', 'Notes', 'Stats', 'Plan', 'Settings'],
    );
    expect(tester.takeException(), isNull);

    _setViewport(tester, const Size(320, 568));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    _setViewport(tester, const Size(768, 1024));
    await tester.pumpAndSettle();
    expect(
      AppResponsive.isTablet(tester.element(find.byType(AppShell))),
      isTrue,
    );
    expect(find.byType(AppNavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    _setViewport(tester, const Size(812, 375));
    await tester.pumpAndSettle();
    expect(find.byType(AppNavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    _setViewport(tester, const Size(900, 360));
    await tester.pumpAndSettle();
    final rail = tester.widget<NavigationRail>(
      find.byKey(const ValueKey('app-navigation-rail')),
    );
    expect(
      AppResponsive.isTablet(tester.element(find.byType(AppShell))),
      isTrue,
    );
    expect(rail.scrollable, isTrue);
    expect(tester.takeException(), isNull);

    _setViewport(tester, const Size(1280, 900));
    await tester.pumpAndSettle();
    expect(
      AppResponsive.isDesktop(tester.element(find.byType(AppShell))),
      isTrue,
    );
    expect(find.byType(AppNavigationBar), findsNothing);
    expect(find.byKey(const ValueKey('app-navigation-rail')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the selected section when the window changes size', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(900, 800));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final notesDestination = find.descendant(
      of: find.byKey(const ValueKey('app-navigation-rail')),
      matching: find.text('Notes'),
    );
    await tester.tap(notesDestination);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<NavigationRail>(
            find.byKey(const ValueKey('app-navigation-rail')),
          )
          .selectedIndex,
      2,
    );

    _setViewport(tester, const Size(320, 568));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<AppNavigationBar>(find.byType(AppNavigationBar))
          .selectedIndex,
      2,
    );
    expect(
      tester.widget<IndexedStack>(find.byType(IndexedStack).first).index,
      2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('all main sections remain usable on a narrow phone', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(320, 568));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    const destinations = [
      (Icons.home_outlined, 0),
      (Icons.check_circle_outline, 1),
      (Icons.note_outlined, 2),
      (Icons.insights_outlined, 3),
      (Icons.calendar_month_outlined, 4),
      (Icons.settings_outlined, 5),
    ];
    for (final (icon, index) in destinations) {
      final destination = find.descendant(
        of: find.byType(AppNavigationBar),
        matching: find.byIcon(icon),
      );
      await tester.ensureVisible(destination);
      await tester.tap(destination);
      await tester.pumpAndSettle();
      expect(
        tester.widget<AppNavigationBar>(find.byType(AppNavigationBar)).selectedIndex,
        index,
        reason: 'selected destination $index',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'keeps form content readable on wide screens without limiting mobile',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      _setViewport(tester, const Size(1440, 900));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppResponsiveFormScrollView(
              child: SizedBox(
                key: ValueKey('responsive-form-content'),
                width: double.infinity,
                height: 100,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.byKey(const ValueKey('responsive-form-content')))
            .width,
        lessThanOrEqualTo(AppResponsive.formMaxWidth),
      );

      _setViewport(tester, const Size(390, 844));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.byKey(const ValueKey('responsive-form-content')))
            .width,
        390,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('onboarding content remains scrollable in landscape', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(812, 375));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: OnboardingScreen(onComplete: () {}, onSkip: () {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Organize your life'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
