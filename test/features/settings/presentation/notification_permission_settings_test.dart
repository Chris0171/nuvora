import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/services/permission_service.dart';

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

void main() {
  Future<void> showSettings(WidgetTester tester, _FakePermissionService service) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        permissionServiceProvider.overrideWithValue(service),
        tasksProvider.overrideWith((ref) async => []),
        notesProvider.overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: SettingsScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Notifications'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows enabled without a request action', (tester) async {
    await showSettings(tester, _FakePermissionService(NotificationPermissionStatus.granted));
    expect(find.text('Enabled'), findsOneWidget);
    expect(find.text('Request permission'), findsNothing);
  });

  testWidgets('shows disabled and offers a request when denied', (tester) async {
    await showSettings(tester, _FakePermissionService(NotificationPermissionStatus.denied));
    expect(find.text('Disabled'), findsOneWidget);
    expect(find.text('Request permission'), findsOneWidget);
  });

  testWidgets('canceling the explanation never requests permission', (tester) async {
    final service = _FakePermissionService(NotificationPermissionStatus.notDetermined);
    await showSettings(tester, service);
    expect(find.text('Permission required'), findsOneWidget);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    expect(find.text('Never miss an important reminder'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(service.requests, 0);
  });

  testWidgets('accepted request updates the displayed status', (tester) async {
    final service = _FakePermissionService(NotificationPermissionStatus.notDetermined)
      ..requestResult = NotificationPermissionStatus.granted;
    await showSettings(tester, service);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable notifications'));
    await tester.pumpAndSettle();
    expect(service.requests, 1);
    expect(find.text('Enabled'), findsOneWidget);
    expect(find.text('Notifications enabled.'), findsOneWidget);
  });

  testWidgets('a rejected request leaves the app usable and offers retry', (tester) async {
    final service = _FakePermissionService(NotificationPermissionStatus.notDetermined)
      ..requestResult = NotificationPermissionStatus.denied;
    await showSettings(tester, service);
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Disabled'), findsOneWidget);
    expect(find.text('Request permission'), findsOneWidget);
    expect(find.text('Notifications are not enabled. You can try again later.'), findsOneWidget);
  });

  testWidgets('restricted and unsupported statuses do not offer a request', (tester) async {
    final service = _FakePermissionService(NotificationPermissionStatus.restricted);
    await showSettings(tester, service);
    expect(find.text('Restricted'), findsOneWidget);
    expect(find.text('Request permission'), findsNothing);
    service.current = NotificationPermissionStatus.unsupported;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Unavailable on this device'), findsOneWidget);
  });

  testWidgets('opens settings after explanation and refreshes on resume', (tester) async {
    final service = _FakePermissionService(NotificationPermissionStatus.permanentlyDenied);
    await showSettings(tester, service);
    expect(find.text('Disabled'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications are disabled'), findsOneWidget);
    await tester.tap(find.text('Open settings').last);
    await tester.pumpAndSettle();
    expect(service.settingsOpens, 1);
    service.current = NotificationPermissionStatus.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Enabled'), findsOneWidget);
  });
}
