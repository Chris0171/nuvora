import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  var failInitialize = false;
  var failOperation = false;
  Object? operationResult;

  setUpAll(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  setUp(() {
    calls.clear();
    failInitialize = false;
    failOperation = false;
    operationResult = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initialize' && failInitialize) {
        throw PlatformException(code: 'init_failed');
      }
      if (call.method == 'initialize') return true;
      if (call.method == 'canScheduleExactNotifications') return true;
      if (failOperation && call.method != 'initialize') {
        throw PlatformException(code: 'operation_failed');
      }
      if (call.method == 'pendingNotificationRequests') {
        return operationResult ?? <Map<String, Object?>>[];
      }
      return operationResult;
    });
  });

  tearDownAll(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('initialization errors are surfaced and can be retried', () async {
    final service = NotificationService();
    expect(service.isInitialized, isFalse);
    failInitialize = true;
    await expectLater(
      service.initialize(),
      throwsA(isA<NotificationInitializationException>()),
    );
    expect(service.isInitialized, isFalse);

    failInitialize = false;
    await service.initialize();
    expect(service.isInitialized, isTrue);
    expect(
      calls.map((call) => call.method),
      containsAll(['initialize', 'createNotificationChannel']),
    );
  });

  test('initialization is idempotent', () async {
    final service = NotificationService();
    final before = calls.length;
    await service.initialize();
    expect(service.isInitialized, isTrue);
    expect(calls.length, before);
  });

  test(
    'localizes channel metadata without touching pending notifications',
    () async {
      final service = NotificationService();
      await service.updateChannelLanguage('en');
      final english =
          calls
                  .singleWhere(
                    (call) => call.method == 'createNotificationChannel',
                  )
                  .arguments
              as Map;
      expect(english['id'], 'nuvora_reminders_channel');
      expect(english['name'], 'Reminders');
      expect(
        english['description'],
        'Notifications for Nuvora reminders and tasks',
      );

      calls.clear();
      await service.updateChannelLanguage('es');
      final spanish =
          calls
                  .singleWhere(
                    (call) => call.method == 'createNotificationChannel',
                  )
                  .arguments
              as Map;
      expect(spanish['id'], 'nuvora_reminders_channel');
      expect(spanish['name'], 'Recordatorios');
      expect(
        spanish['description'],
        'Notificaciones de recordatorios y tareas de Nuvora',
      );
      expect(calls.map((call) => call.method), ['createNotificationChannel']);
    },
  );

  test('sends user content unchanged with localized channel details', () async {
    final service = NotificationService();
    for (final language in ['es', 'en']) {
      await service.updateChannelLanguage(language);
      calls.clear();
      final when = DateTime.now().add(const Duration(days: 1));
      await service.scheduleNotification(
        id: 21,
        title: 'Título: Buy milk',
        body: 'Descripción: no traducir',
        scheduledDateTime: when,
        payload: 'user payload',
      );
      final args =
          calls.singleWhere((call) => call.method == 'zonedSchedule').arguments
              as Map;
      final details = args['platformSpecifics'] as Map;
      expect(args['id'], 21);
      expect(args['title'], 'Título: Buy milk');
      expect(args['body'], 'Descripción: no traducir');
      expect(args['payload'], 'user payload');
      expect(
        DateTime.parse(args['scheduledDateTimeISO8601'] as String).toUtc(),
        when.toUtc(),
      );
      expect(
        details['channelName'],
        language == 'es' ? 'Recordatorios' : 'Reminders',
      );
      expect(
        details['channelDescription'],
        language == 'es'
            ? 'Notificaciones de recordatorios y tareas de Nuvora'
            : 'Notifications for Nuvora reminders and tasks',
      );
      expect(
        calls.any(
          (call) => call.method == 'cancel' || call.method == 'cancelAll',
        ),
        isFalse,
      );
    }
  });

  test('shows an immediate notification', () async {
    await NotificationService().showNotification(
      id: 1,
      title: 'Title',
      body: 'Body',
    );
    final call = calls.singleWhere((call) => call.method == 'show');
    expect(call.arguments, isA<Map>());
    expect((call.arguments as Map)['id'], 1);
    expect((call.arguments as Map)['title'], 'Title');
    expect((call.arguments as Map)['body'], 'Body');
  });

  test('schedules a future notification', () async {
    final when = DateTime.now().add(const Duration(hours: 1));
    await NotificationService().scheduleNotification(
      id: 2,
      title: 'Title',
      body: 'Body',
      scheduledDateTime: when,
    );
    final call = calls.singleWhere((call) => call.method == 'zonedSchedule');
    final args = call.arguments as Map;
    expect(args['id'], 2);
    expect(args['title'], 'Title');
    expect(args['body'], 'Body');
    expect(args['matchDateTimeComponents'], isNull);
  });

  test('rejects past dates before calling the platform', () async {
    final before = calls.length;
    await expectLater(
      NotificationService().scheduleNotification(
        id: 3,
        title: 'Title',
        body: 'Body',
        scheduledDateTime: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
      throwsA(isA<NotificationOperationException>()),
    );
    expect(calls.length, before);
  });

  test('wraps scheduling platform errors', () async {
    failOperation = true;
    await expectLater(
      NotificationService().scheduleNotification(
        id: 4,
        title: 'Title',
        body: 'Body',
        scheduledDateTime: DateTime.now().add(const Duration(hours: 1)),
      ),
      throwsA(isA<NotificationOperationException>()),
    );
  });

  test('cancels a single notification and reports errors', () async {
    final service = NotificationService();
    await service.cancelNotification(5);
    expect(
      (calls.singleWhere((call) => call.method == 'cancel').arguments
          as Map)['id'],
      5,
    );

    failOperation = true;
    await expectLater(
      service.cancelNotification(6),
      throwsA(isA<NotificationOperationException>()),
    );
  });

  test('cancels all notifications and retrieves pending requests', () async {
    await NotificationService().cancelAllNotifications();
    expect(calls.any((call) => call.method == 'cancelAll'), isTrue);

    operationResult = [
      {'id': 7, 'title': 'Pending', 'body': 'Body', 'payload': null},
    ];
    final pending = await NotificationService().getPendingNotifications();
    expect(pending.map((item) => item.id), [7]);
  });
}
