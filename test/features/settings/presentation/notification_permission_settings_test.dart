import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/backup_file_picker.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/application/data_export_provider.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:nuvora/features/settings/application/data_export_share_service.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/permission_service.dart';

import '../application/backup_document_test.dart' as fixtures;

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository(this.settings);

  UserSettings settings;
  Object? loadError;
  Object? saveError;

  @override
  Future<UserSettings> getSettings() async {
    if (loadError != null) throw loadError!;
    return settings;
  }

  @override
  Future<void> saveSettings(UserSettings value) async {
    if (saveError != null) throw saveError!;
    settings = value;
  }
}

class _FakePermissionService extends PermissionService {
  _FakePermissionService(this.current);

  NotificationPermissionStatus current;
  NotificationPermissionStatus? requestResult;
  int requests = 0;
  int settingsOpens = 0;

  @override
  Future<NotificationPermissionStatus> status() async => current;

  @override
  Future<NotificationPermissionStatus> request() async {
    requests++;
    return current = requestResult ?? current;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpens++;
    return true;
  }
}

class _FakeDataExportService implements UserDataExportService {
  int calls = 0;
  Object? error;

  @override
  Future<UserDataExport> createExport() async {
    calls++;
    if (error != null) throw error!;
    return UserDataExport(
      fileName: 'nuvora-export-test.json',
      content: '{"format":"nuvora-data-export"}',
      exportedAt: DateTime.utc(2025),
    );
  }
}

class _FakeDataExportShareService implements DataExportShareService {
  DataExportShareOutcome outcome = DataExportShareOutcome.opened;
  UserDataExport? lastExport;
  int calls = 0;

  @override
  Future<DataExportShareOutcome> share(
    UserDataExport export, {
    Rect? sharePositionOrigin,
  }) async {
    calls++;
    lastExport = export;
    return outcome;
  }
}

Future<void> _ensureVisibleAfterScrolling(
  WidgetTester tester,
  Finder finder,
) async {
  for (var attempt = 0; attempt < 12 && finder.evaluate().isEmpty; attempt++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pumpAndSettle();
  }
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  Future<void> showSettings(
    WidgetTester tester,
    _FakePermissionService service, {
    _MemorySettingsRepository? settingsRepository,
    _FakeDataExportService? exportService,
    _FakeDataExportShareService? shareService,
    Future<String?> Function()? backupPicker,
    Future<void> Function(String)? restore,
    MediaQueryData? mediaQueryData,
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          permissionServiceProvider.overrideWithValue(service),
          tasksProvider.overrideWith((ref) async => []),
          notesProvider.overrideWith((ref) async => []),
          settingsRepositoryProvider.overrideWithValue(
            settingsRepository ??
                _MemorySettingsRepository(const UserSettings()),
          ),
          dataExportServiceProvider.overrideWithValue(
            exportService ?? _FakeDataExportService(),
          ),
          dataExportShareServiceProvider.overrideWithValue(
            shareService ?? _FakeDataExportShareService(),
          ),
          if (backupPicker != null)
            backupFilePickerProvider.overrideWithValue(backupPicker),
          if (restore != null) restoreBackupProvider.overrideWithValue(restore),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: mediaQueryData == null
              ? const SettingsScreen()
              : MediaQuery(data: mediaQueryData, child: const SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _ensureVisibleAfterScrolling(
      tester,
      find.text(
        locale.languageCode == 'es' ? 'Notificaciones' : 'Notifications',
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Spanish notification settings explain the permission request', (
    tester,
  ) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.notDetermined,
    );
    await showSettings(tester, service, locale: const Locale('es'));
    expect(find.text('No solicitado'), findsOneWidget);
    await tester.tap(find.text('Activar'));
    await tester.pumpAndSettle();
    expect(
      find.text('No te pierdas un recordatorio importante'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(service.requests, 0);
  });

  testWidgets('valid backup shows a summary and cancel preserves data', (
    tester,
  ) async {
    final source = jsonEncode(fixtures.fixture());
    var pickerCalls = 0;
    var restoreCalls = 0;
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      backupPicker: () async {
        pickerCalls++;
        return source;
      },
      restore: (_) async => restoreCalls++,
    );
    final button = find.byKey(const ValueKey('settings-restore-data'));
    await _ensureVisibleAfterScrolling(tester, button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Restore backup?'), findsOneWidget);
    expect(find.text('Tasks: 1'), findsOneWidget);
    expect(find.text('Analytics: 1'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(pickerCalls, 1);
    expect(restoreCalls, 0);
  });

  testWidgets('Spanish backup confirmation localizes the summary', (
    tester,
  ) async {
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      locale: const Locale('es'),
      backupPicker: () async => jsonEncode(fixtures.fixture()),
    );
    final button = find.byKey(const ValueKey('settings-restore-data'));
    await _ensureVisibleAfterScrolling(tester, button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('¿Restaurar copia?'), findsOneWidget);
    expect(find.text('Tareas: 1'), findsOneWidget);
    expect(find.text('Reemplazar datos'), findsOneWidget);
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();
  });

  testWidgets('corrupt and unsupported backups never request confirmation', (
    tester,
  ) async {
    var source = '{';
    var restoreCalls = 0;
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      backupPicker: () async => source,
      restore: (_) async => restoreCalls++,
    );
    final button = find.byKey(const ValueKey('settings-restore-data'));
    await _ensureVisibleAfterScrolling(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Invalid or unsupported backup.'),
      findsOneWidget,
    );
    expect(find.text('Restore backup?'), findsNothing);
    final unsupported = fixtures.fixture()..['formatVersion'] = 999;
    source = jsonEncode(unsupported);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Invalid or unsupported backup.'),
      findsOneWidget,
    );
    expect(restoreCalls, 0);
  });

  testWidgets('shows persisted user preferences', (tester) async {
    final settingsRepository = _MemorySettingsRepository(
      const UserSettings(
        themePreference: ThemePreference.dark,
        accentColor: AccentColorPreference.rose,
        notificationsEnabled: false,
        language: 'es',
      ),
    );
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: settingsRepository,
    );
    await tester.ensureVisible(find.text('Saved preferences'));
    await tester.pumpAndSettle();

    final themeSelector = tester.widget<SegmentedButton<ThemePreference>>(
      find.byKey(const ValueKey('settings-theme-preference')),
    );
    expect(themeSelector.selected, {ThemePreference.dark});
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const ValueKey('settings-accent-color-rose')),
          )
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('settings-notifications-enabled')),
          )
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<DropdownButton<String>>(
            find.byKey(const ValueKey('settings-language')),
          )
          .value,
      'es',
    );
  });

  testWidgets('unsupported saved language is visible and can be changed', (
    tester,
  ) async {
    final repository = _MemorySettingsRepository(
      const UserSettings(language: 'fr'),
    );
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: repository,
    );
    final selector = find.byKey(const ValueKey('settings-language'));
    await _ensureVisibleAfterScrolling(tester, selector);
    expect(find.text('Unsupported language: fr'), findsOneWidget);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(repository.settings.language, 'en');
  });

  testWidgets('language save failure keeps the previous preference', (
    tester,
  ) async {
    final repository = _MemorySettingsRepository(
      const UserSettings(language: 'es'),
    )..saveError = StateError('write failed');
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: repository,
    );
    final selector = find.byKey(const ValueKey('settings-language'));
    await _ensureVisibleAfterScrolling(tester, selector);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(repository.settings.language, 'es');
    expect(
      find.text('Could not save the language. Please try again.'),
      findsOneWidget,
    );
    expect(tester.widget<DropdownButton<String>>(selector).value, 'es');
  });

  testWidgets('changing accent color persists and updates its selection', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository(const UserSettings());
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: settingsRepository,
    );
    final accentOption = find.byKey(
      const ValueKey('settings-accent-color-teal'),
    );
    await tester.ensureVisible(accentOption);
    await tester.pumpAndSettle();
    await tester.tap(accentOption);
    await tester.pumpAndSettle();

    expect(settingsRepository.settings.accentColor, AccentColorPreference.teal);
    expect(tester.widget<ChoiceChip>(accentOption).selected, isTrue);
  });

  testWidgets('changing theme persists and updates the selected option', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository(const UserSettings());
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: settingsRepository,
    );
    final selectorFinder = find.byKey(
      const ValueKey('settings-theme-preference'),
    );
    await tester.ensureVisible(selectorFinder);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: selectorFinder, matching: find.text('Dark')),
    );
    await tester.pumpAndSettle();

    expect(settingsRepository.settings.themePreference, ThemePreference.dark);
    expect(
      tester.widget<SegmentedButton<ThemePreference>>(selectorFinder).selected,
      {ThemePreference.dark},
    );
  });

  testWidgets('offers retry when saved preferences fail to load', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository(const UserSettings())
      ..loadError = StateError('offline');
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      settingsRepository: settingsRepository,
    );
    await tester.ensureVisible(find.text('Saved preferences'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not load preferences from this device.'),
      findsOneWidget,
    );

    settingsRepository.loadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);
  });

  testWidgets('shows granted permission without a request action', (
    tester,
  ) async {
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
    );
    expect(find.text('Granted'), findsOneWidget);
    expect(find.text('Request permission'), findsNothing);
  });

  testWidgets('shows disabled and offers a request when denied', (
    tester,
  ) async {
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.denied),
    );
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text('Request permission'), findsOneWidget);
  });

  testWidgets(
    'global notifications preference is separate from device permission',
    (tester) async {
      final settingsRepository = _MemorySettingsRepository(
        const UserSettings(),
      );
      await showSettings(
        tester,
        _FakePermissionService(NotificationPermissionStatus.denied),
        settingsRepository: settingsRepository,
      );
      final toggle = find.byKey(
        const ValueKey('settings-notifications-enabled'),
      );

      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(find.text('Denied'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(settingsRepository.settings.notificationsEnabled, isFalse);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expect(find.text('Denied'), findsOneWidget);
    },
  );

  testWidgets('canceling the explanation never requests permission', (
    tester,
  ) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.notDetermined,
    );
    await showSettings(tester, service);
    expect(find.text('Not requested'), findsOneWidget);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    expect(find.text('Never miss an important reminder'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(service.requests, 0);
  });

  testWidgets('accepted request updates the displayed status', (tester) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.notDetermined,
    )..requestResult = NotificationPermissionStatus.granted;
    await showSettings(tester, service);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable notifications'));
    await tester.pumpAndSettle();
    expect(service.requests, 1);
    expect(find.text('Granted'), findsOneWidget);
    expect(find.text('Device permission granted.'), findsOneWidget);
  });

  testWidgets('a rejected request leaves the app usable and offers retry', (
    tester,
  ) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.notDetermined,
    )..requestResult = NotificationPermissionStatus.denied;
    await showSettings(tester, service);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text('Request permission'), findsOneWidget);
    expect(
      find.text('Device permission not granted. You can try again later.'),
      findsOneWidget,
    );
  });

  testWidgets('restricted and unsupported statuses do not offer a request', (
    tester,
  ) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.restricted,
    );
    await showSettings(tester, service);
    expect(find.text('Restricted'), findsOneWidget);
    expect(find.text('Request permission'), findsNothing);
    service.current = NotificationPermissionStatus.unsupported;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Unavailable on this device'), findsOneWidget);
  });

  testWidgets('opens settings after explanation and refreshes on resume', (
    tester,
  ) async {
    final service = _FakePermissionService(
      NotificationPermissionStatus.permanentlyDenied,
    );
    await showSettings(tester, service);
    expect(find.text('Blocked'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(find.text('Device notifications are blocked'), findsOneWidget);
    await tester.tap(find.text('Open settings').last);
    await tester.pumpAndSettle();
    expect(service.settingsOpens, 1);
    service.current = NotificationPermissionStatus.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Granted'), findsOneWidget);
  });

  testWidgets('exports data and opens the platform share sheet', (
    tester,
  ) async {
    final exportService = _FakeDataExportService();
    final shareService = _FakeDataExportShareService();
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      exportService: exportService,
      shareService: shareService,
    );
    final button = find.byKey(const ValueKey('settings-export-data'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Export tasks, categories, notes, reminders, preferences, and Analytics as JSON. '
        'Includes archived and soft-deleted items. '
        'Version 2 backups can be restored.',
      ),
      findsOneWidget,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(exportService.calls, 1);
    expect(shareService.calls, 1);
    expect(shareService.lastExport?.fileName, 'nuvora-export-test.json');
    expect(
      find.text('Export is ready. Choose where to save or share it.'),
      findsOneWidget,
    );
  });

  testWidgets('reports export failures without opening the share sheet', (
    tester,
  ) async {
    final exportService = _FakeDataExportService()
      ..error = StateError('database unavailable');
    final shareService = _FakeDataExportShareService();
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      exportService: exportService,
      shareService: shareService,
    );
    final button = find.byKey(const ValueKey('settings-export-data'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(shareService.calls, 0);
    expect(
      find.text('Could not export your data. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('reports a dismissed share sheet as a canceled export', (
    tester,
  ) async {
    final exportService = _FakeDataExportService();
    final shareService = _FakeDataExportShareService()
      ..outcome = DataExportShareOutcome.dismissed;
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
      exportService: exportService,
      shareService: shareService,
    );
    final button = find.byKey(const ValueKey('settings-export-data'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(
      find.text('Export canceled. Your data was not changed.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Settings stays usable on a compact screen with large system text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await showSettings(
        tester,
        _FakePermissionService(NotificationPermissionStatus.granted),
        mediaQueryData: MediaQueryData.fromView(
          tester.view,
        ).copyWith(textScaler: TextScaler.linear(1.8)),
      );

      final exportButton = find.byKey(const ValueKey('settings-export-data'));
      await _ensureVisibleAfterScrolling(tester, exportButton);

      expect(exportButton, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('non-interactive metadata rows do not imply navigation', (
    tester,
  ) async {
    await showSettings(
      tester,
      _FakePermissionService(NotificationPermissionStatus.granted),
    );
    await tester.ensureVisible(find.text('Version'));
    await tester.pumpAndSettle();

    final versionRow = find
        .ancestor(of: find.text('Version'), matching: find.byType(Row))
        .first;
    expect(
      find.descendant(
        of: versionRow,
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
