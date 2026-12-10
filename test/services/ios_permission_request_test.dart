import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/services/permission_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const nativeChannel = MethodChannel('nuvora/notification_permissions');
  const pluginChannel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUpAll(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  });

  tearDownAll(() {
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(nativeChannel, null);
    messenger.setMockMethodCallHandler(pluginChannel, null);
  });

  test('requests iOS authorization and reports the resulting native status', () async {
    var status = 'notDetermined';
    messenger.setMockMethodCallHandler(nativeChannel, (call) async => status);
    messenger.setMockMethodCallHandler(pluginChannel, (call) async {
      expect(call.method, 'requestPermissions');
      expect(call.arguments, containsPair('alert', true));
      expect(call.arguments, containsPair('sound', true));
      expect(call.arguments, containsPair('badge', true));
      status = 'permanentlyDenied';
      return false;
    });

    final service = PermissionService(
      plugin: FlutterLocalNotificationsPlugin(),
      platform: TargetPlatform.iOS,
    );
    expect(await service.request(), NotificationPermissionStatus.permanentlyDenied);
  });
}
