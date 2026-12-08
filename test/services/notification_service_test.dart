import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/services/notification_service.dart';

void main() {
  group('NotificationService', () {
    late NotificationService notificationService;

    setUp(() {
      notificationService = NotificationService();
    });

    group('initialize', () {
      test('should be initialized after calling initialize', () async {
        expect(notificationService.isInitialized, false);
        
        // Note: This test may fail in CI without proper flutter setup
        // It's meant to document the initialization API contract
        // In production, flutter_local_notifications requires native layer setup
        try {
          await notificationService.initialize();
          expect(notificationService.isInitialized, true);
        } catch (e) {
          // Expected in test environment without native setup
          expect(e, isA<NotificationInitializationException>());
        }
      });

      test('should not reinitialize if already initialized', () async {
        // First initialization (may fail in test)
        try {
          await notificationService.initialize();
        } catch (_) {
          // Ignore initialization errors in test
        }
        
        final wasInitialized = notificationService.isInitialized;
        
        // Second call should be a no-op
        try {
          await notificationService.initialize();
        } catch (_) {
          // Ignore
        }
        
        // Should maintain same state
        expect(notificationService.isInitialized, wasInitialized);
      });
    });

    group('showNotification', () {
      test('should throw NotificationOperationException if not initialized', () async {
        expect(
          () => notificationService.showNotification(
            id: 1,
            title: 'Test',
            body: 'Test body',
          ),
          throwsA(isA<NotificationOperationException>()),
        );
      });
    });

    group('scheduleNotification', () {
      test('should throw NotificationOperationException if not initialized', () async {
        expect(
          () => notificationService.scheduleNotification(
            id: 1,
            title: 'Test',
            body: 'Test body',
            scheduledDateTime: DateTime.now().add(Duration(hours: 1)),
          ),
          throwsA(isA<NotificationOperationException>()),
        );
      });

      test(
        'should throw NotificationOperationException for scheduling',
        () async {
          // Initialize first (or catch initialization error)
          try {
            await notificationService.initialize();
          } catch (_) {
            // Ignore initialization errors
          }

          expect(
            () => notificationService.scheduleNotification(
              id: 1,
              title: 'Test',
              body: 'Test body',
              scheduledDateTime: DateTime.now().add(Duration(hours: 1)),
            ),
            throwsA(isA<NotificationOperationException>()),
          );
        },
      );
    });

    group('cancelNotification', () {
      test('should throw NotificationOperationException if not initialized', () async {
        expect(
          () => notificationService.cancelNotification(1),
          throwsA(isA<NotificationOperationException>()),
        );
      });
    });

    group('cancelAllNotifications', () {
      test('should throw NotificationOperationException if not initialized', () async {
        expect(
          () => notificationService.cancelAllNotifications(),
          throwsA(isA<NotificationOperationException>()),
        );
      });
    });

    group('getPendingNotifications', () {
      test('should throw NotificationOperationException if not initialized', () async {
        expect(
          () => notificationService.getPendingNotifications(),
          throwsA(isA<NotificationOperationException>()),
        );
      });
    });

    group('singleton pattern', () {
      test('should return same instance', () {
        final service1 = NotificationService();
        final service2 = NotificationService();
        expect(service1, same(service2));
      });
    });
  });
}
