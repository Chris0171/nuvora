import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/core/widgets/app_navigation_bar.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/presentation/screens/notes_screen.dart';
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
import 'package:nuvora/l10n/generated/app_localizations.dart';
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

class _MemoryInsightsSnapshotRepository implements InsightsSnapshotRepository {
  int historyQueries = 0;

  @override
  Future<int> getDataGeneration() async => 0;

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async => true;

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async => null;

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async {
    historyQueries++;
    return [];
  }
}

Widget _app({
  ThemeData? theme,
  bool disableAnimations = false,
  _MemoryInsightsSnapshotRepository? snapshotRepository,
  Locale locale = const Locale('en'),
  List<Task> tasks = const [],
}) {
  return ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(_MemorySettingsRepository()),
      insightsSnapshotRepositoryProvider.overrideWithValue(
        snapshotRepository ?? _MemoryInsightsSnapshotRepository(),
      ),
      notificationPermissionProvider.overrideWith(
        (ref) async => NotificationPermissionStatus.unsupported,
      ),
      tasksProvider.overrideWith((ref) async => tasks),
      activeTasksProvider.overrideWith((ref) async => <Task>[]),
      archivedTasksProvider.overrideWith((ref) async => <Task>[]),
      categoriesProvider.overrideWith((ref) async => <Category>[]),
      notesProvider.overrideWith((ref) async => <Note>[]),
      activeNotesProvider.overrideWith((ref) async => <Note>[]),
      unfilteredActiveNotesProvider.overrideWith((ref) async => <Note>[]),
      archivedNotesProvider.overrideWith((ref) async => <Note>[]),
      remindersProvider.overrideWith((ref) async => <Reminder>[]),
    ],
    child: MaterialApp(
      theme: theme ?? AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: const AppShell(),
        ),
      ),
    ),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

void main() {
  testWidgets('every entry into Home fills the progress ring from zero', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        tasks: [
          for (final done in [true, false])
            Task(
              id: '$done',
              title: '$done',
              createdAt: now,
              dueDate: now,
              isCompleted: done,
              priority: Priority.medium,
              repeatType: RepeatType.none,
              archived: false,
            ),
        ],
      ),
    );
    final ring = find.byKey(const ValueKey('home-daily-progress'));
    double value() => tester.widget<CircularProgressIndicator>(ring).value!;
    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await tester.pumpAndSettle();
    expect(value(), 0.5);

    Future<void> open(String id) async {
      await tester.tap(find.byKey(ValueKey('navigation-destination-$id')));
      await tester.pumpAndSettle();
    }

    Future<void> expectFill() async {
      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-Home')),
      );
      await tester.pump();
      expect(value(), 0);
      await frames(25);
      expect(value(), inExclusiveRange(0, 0.5));
    }

    // Home -> Notes -> Home, then leave halfway and come back again.
    await open('Notes');
    await expectFill();
    await open('Notes');
    await expectFill();
    await tester.pumpAndSettle();
    expect(value(), 0.5);

    final bar = tester.widget<AppNavigationBar>(find.byType(AppNavigationBar));
    for (var section = 1; section < bar.destinations.length; section++) {
      tester
          .widget<AppNavigationBar>(find.byType(AppNavigationBar))
          .onDestinationSelected(section);
      await tester.pumpAndSettle();
      await expectFill();
      await tester.pumpAndSettle();
      expect(value(), 0.5);
    }

    await tester.tap(find.byKey(const ValueKey('navigation-destination-Home')));
    await tester.pump();
    expect(value(), 0.5, reason: 'selecting Home again is not a new entry');
  });

  testWidgets('navigation updates language without changing destinations', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app(locale: const Locale('es')));
    await tester.pumpAndSettle();
    final bar = tester.widget<AppNavigationBar>(find.byType(AppNavigationBar));
    expect(bar.destinations.map((destination) => destination.label), [
      'Inicio',
      'Tareas',
      'Notas',
      'Insights',
      'Calendario',
      'Ajustes',
      'Buscar',
    ]);
    expect(
      find.byKey(const ValueKey('navigation-destination-Tasks')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('navigation-destination-more')));
    await tester.pumpAndSettle();
    expect(find.text('Más secciones'), findsOneWidget);
    expect(find.byTooltip('Cerrar secciones'), findsOneWidget);
  });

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
      ['Home', 'Tasks', 'Notes', 'Insights', 'Calendar', 'Settings', 'Search'],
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

  testWidgets('loads historical snapshots only when Insights is active', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(390, 844));
    final snapshotRepository = _MemoryInsightsSnapshotRepository();
    await tester.pumpWidget(_app(snapshotRepository: snapshotRepository));
    await tester.pumpAndSettle();
    expect(snapshotRepository.historyQueries, 0);

    await tester.tap(find.byKey(const ValueKey('navigation-destination-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('more-destination-3')));
    await tester.pumpAndSettle();

    expect(snapshotRepository.historyQueries, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('direct destinations and More sections remain usable on mobile', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semanticsHandle = tester.ensureSemantics();

    _setViewport(tester, const Size(320, 568));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('active-navigation-label-Home')),
      findsOneWidget,
    );
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('navigation-destination-Home')),
          )
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      ui.Tristate.isTrue,
    );
    for (final key in [
      const ValueKey('navigation-destination-Home'),
      const ValueKey('navigation-destination-Tasks'),
      const ValueKey('navigation-destination-Notes'),
      const ValueKey('navigation-destination-more'),
    ]) {
      final targetSize = tester.getSize(find.byKey(key));
      expect(targetSize.width, greaterThanOrEqualTo(48));
      expect(targetSize.height, greaterThanOrEqualTo(48));
    }

    for (final label in ['Tasks', 'Notes']) {
      await tester.tap(find.byKey(ValueKey('navigation-destination-$label')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('active-navigation-label-$label')),
        findsOneWidget,
        reason: 'active section label $label',
      );
    }

    for (final (index, label) in [
      (3, 'Insights'),
      (4, 'Calendar'),
      (5, 'Settings'),
      (6, 'Search'),
    ]) {
      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-more')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('more-navigation-title')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ValueKey('more-destination-$index')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(ValueKey('active-navigation-label-$label')),
        findsOneWidget,
      );
      expect(
        tester
            .getSemantics(
              find.byKey(const ValueKey('navigation-destination-more')),
            )
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(
              find.byKey(const ValueKey('navigation-destination-more')),
            )
            .getSemanticsData()
            .label,
        'More',
      );
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack).first).index,
        index,
      );
      expect(tester.takeException(), isNull);
    }
    semanticsHandle.dispose();
  });

  testWidgets('More dismisses on outside tap and system back', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('navigation-destination-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('more-navigation-title')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('more-navigation-title')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('navigation-destination-more')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(12, 12));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('more-navigation-title')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'active label is centered and Notes stays mounted in IndexedStack',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      _setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      final bar = find.byKey(const ValueKey('app-navigation-bar-surface'));
      final homeLabel = find.byKey(
        const ValueKey('active-navigation-label-Home'),
      );
      expect(
        tester.getCenter(homeLabel).dx,
        closeTo(tester.getCenter(bar).dx, 0.1),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('navigation-destination-Home')),
          matching: find.byType(Text),
        ),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-Notes')),
      );
      await tester.pumpAndSettle();
      final notesElement = tester.element(find.byType(NotesScreen));

      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-Home')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-Notes')),
      );
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(NotesScreen)), same(notesElement));
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack).first).index,
        2,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'navigation uses the active theme and selected section semantics',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semanticsHandle = tester.ensureSemantics();

      _setViewport(tester, const Size(390, 844));
      final themes = [
        AppTheme.light(seedColor: const Color(0xFF008577)),
        AppTheme.dark(seedColor: const Color(0xFF008577)),
      ];
      for (final theme in themes) {
        await tester.pumpWidget(_app(theme: theme));
        await tester.pumpAndSettle();

        final surface = tester.widget<DecoratedBox>(
          find.byKey(const ValueKey('app-navigation-bar-surface')),
        );
        expect(
          (surface.decoration as BoxDecoration).color,
          theme.colorScheme.surface,
        );
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey('navigation-destination-Home')),
              )
              .getSemanticsData()
              .label,
          'Home',
        );
        final homeIcon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const ValueKey('navigation-destination-Home')),
            matching: find.byIcon(Icons.home_outlined),
          ),
        );
        expect(homeIcon.color, theme.colorScheme.onPrimaryContainer);

        await tester.tap(
          find.byKey(const ValueKey('navigation-destination-more')),
        );
        await tester.pumpAndSettle();
        final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet).last);
        expect(sheet.backgroundColor, theme.colorScheme.surface);
        await tester.tap(find.byTooltip('Close sections'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      semanticsHandle.dispose();
    },
  );

  testWidgets('reduced motion keeps secondary navigation responsive', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _setViewport(tester, const Size(320, 568));
    await tester.pumpWidget(_app(disableAnimations: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('navigation-destination-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('more-destination-3')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('active-navigation-label-Insights')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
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
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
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
