import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/services/permission_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('nuvora/notification_permissions');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  PermissionService service({
    TargetPlatform platform = TargetPlatform.android,
    bool isWeb = false,
  }) => PermissionService(
    plugin: FlutterLocalNotificationsPlugin(),
    channel: channel,
    platform: platform,
    isWeb: isWeb,
  );

  void mockChannel(Future<Object?> Function(MethodCall) handler) {
    messenger.setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  group('status', () {
    const statuses = {
      'granted': NotificationPermissionStatus.granted,
      'denied': NotificationPermissionStatus.denied,
      'permanentlyDenied': NotificationPermissionStatus.permanentlyDenied,
      'notDetermined': NotificationPermissionStatus.notDetermined,
      'restricted': NotificationPermissionStatus.restricted,
      'unknown': NotificationPermissionStatus.unknown,
      'unsupported': NotificationPermissionStatus.unsupported,
    };

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final entry in statuses.entries) {
        test('${platform.name} maps ${entry.key}', () async {
          final calls = <String>[];
          mockChannel((call) async {
            calls.add(call.method);
            return entry.key;
          });

          expect(await service(platform: platform).status(), entry.value);
          expect(calls, ['status']);
        });
      }
    }

    for (final value in <String?>['unrecognized', null]) {
      test('throws for unrecognized response $value', () async {
        mockChannel((call) async => value);

        await expectLater(
          service().status(),
          throwsA(
            isA<NotificationPermissionException>().having(
              (error) => error.message,
              'message',
              contains('Unknown permission status'),
            ),
          ),
        );
      });
    }

    test('wraps channel errors', () async {
      mockChannel((call) async {
        throw PlatformException(code: 'status_failed', message: 'status error');
      });

      await expectLater(
        service().status(),
        throwsA(
          isA<NotificationPermissionException>()
              .having(
                (error) => error.message,
                'message',
                contains('Could not check notification permission'),
              )
              .having(
                (error) => error.message,
                'cause',
                contains('status error'),
              ),
        ),
      );
    });
  });

  group('canRequest', () {
    const expected = {
      NotificationPermissionStatus.granted: false,
      NotificationPermissionStatus.denied: true,
      NotificationPermissionStatus.permanentlyDenied: false,
      NotificationPermissionStatus.notDetermined: true,
      NotificationPermissionStatus.restricted: false,
      NotificationPermissionStatus.unknown: true,
      NotificationPermissionStatus.unsupported: false,
    };

    for (final entry in expected.entries) {
      test('${entry.key.name} returns ${entry.value}', () {
        expect(service().canRequest(entry.key), entry.value);
      });
    }
  });

  group('openSettings', () {
    for (final response in <bool?>[true, false, null]) {
      test(
        'returns ${response ?? false} for channel response $response',
        () async {
          final calls = <String>[];
          mockChannel((call) async {
            calls.add(call.method);
            return response;
          });

          expect(await service().openSettings(), response ?? false);
          expect(calls, ['openSettings']);
        },
      );
    }

    test('wraps channel errors', () async {
      mockChannel((call) async {
        throw PlatformException(
          code: 'settings_failed',
          message: 'settings error',
        );
      });

      await expectLater(
        service().openSettings(),
        throwsA(
          isA<NotificationPermissionException>()
              .having(
                (error) => error.message,
                'message',
                contains('Could not open system settings'),
              )
              .having(
                (error) => error.message,
                'cause',
                contains('settings error'),
              ),
        ),
      );
    });
  });

  group('unsupported environments', () {
    for (final platform in [
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.fuchsia,
    ]) {
      test('${platform.name} does not call the channel', () async {
        final calls = <String>[];
        mockChannel((call) async {
          calls.add(call.method);
          return null;
        });

        final permissionService = service(platform: platform);
        expect(
          await permissionService.status(),
          NotificationPermissionStatus.unsupported,
        );
        expect(await permissionService.openSettings(), isFalse);
        expect(calls, isEmpty);
      });
    }

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      test('web on ${platform.name} does not call the channel', () async {
        final calls = <String>[];
        mockChannel((call) async {
          calls.add(call.method);
          return null;
        });

        final permissionService = service(platform: platform, isWeb: true);
        expect(
          await permissionService.status(),
          NotificationPermissionStatus.unsupported,
        );
        expect(await permissionService.openSettings(), isFalse);
        expect(calls, isEmpty);
      });
    }
  });

  group('request', () {
    for (final status in [
      NotificationPermissionStatus.granted,
      NotificationPermissionStatus.permanentlyDenied,
      NotificationPermissionStatus.restricted,
      NotificationPermissionStatus.unsupported,
    ]) {
      test('returns ${status.name} without requesting permission', () async {
        final calls = <String>[];
        mockChannel((call) async {
          calls.add(call.method);
          return status.name;
        });

        expect(await service().request(), status);
        expect(calls, ['status']);
      });
    }
  });
}
