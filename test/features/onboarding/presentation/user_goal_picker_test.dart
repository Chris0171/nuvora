import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/onboarding/presentation/widgets/user_goal_picker.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/settings/presentation/widgets/appearance_preference_pickers.dart';

class _Repository implements SettingsRepository {
  UserSettings settings = const UserSettings(hasCompletedOnboarding: true);
  bool failSave = false;

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings value) async {
    if (failSave) throw const SettingsStorageException('Write failed');
    settings = value;
  }
}

void main() {
  Future<void> showPicker(
    WidgetTester tester,
    _Repository repository, {
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(
                  themeMode == ThemeMode.dark ? 1.5 : 1,
                ),
              ),
              child: const SingleChildScrollView(child: UserGoalPicker()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('selects, deselects and saves optional custom goal', (
    tester,
  ) async {
    final repository = _Repository();
    await showPicker(tester, repository);
    await tester.tap(find.text('Organize my tasks'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.goal, UserGoal.organizeTasks);
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    final chip = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('user-goal-organizeTasks')),
    );
    expect(chip.selected, isTrue);
    await tester.tap(find.text('Organize my tasks'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal, isNull);
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '😀' * 121);
    await tester.tap(find.text('Save goal description'));
    await tester.pumpAndSettle();
    expect(find.text('Use at most 120 characters.'), findsOneWidget);
    expect(repository.settings.userGoal?.customDescription, isNull);
    await tester.enterText(find.byType(TextFormField), '  My projects  ');
    await tester.tap(find.text('Save goal description'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.customDescription, 'My projects');
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Save goal description'));
    await tester.pumpAndSettle();
    expect(repository.settings.userGoal?.customDescription, isNull);
  });

  testWidgets('shows an error and retains the saved choice on failure', (
    tester,
  ) async {
    final repository = _Repository()..failSave = true;
    await showPicker(tester, repository);
    await tester.tap(find.text('Manage my reminders'));
    await tester.pump();
    expect(find.text('Could not save your goal.'), findsOneWidget);
    expect(repository.settings.userGoal, isNull);
  });

  testWidgets('supports dark mode, large text and narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    await showPicker(tester, repository, themeMode: ThemeMode.dark);
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSize(find.byKey(const ValueKey('user-goal-other'))).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('reusable appearance controls update existing preferences', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: const [AccentColorPicker(), ThemePreferencePicker()],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(repository.settings.accentColor, AccentColorPreference.rose);
    expect(repository.settings.themePreference, ThemePreference.dark);
  });

  testWidgets('appearance controls fit a narrow screen with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [AccentColorPicker(), ThemePreferencePicker()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
