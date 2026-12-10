import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/services/notification_service.dart';

enum NotificationPermissionStatus {
	granted,
	denied,
	permanentlyDenied,
	notDetermined,
	restricted,
	unknown,
	unsupported,
}

class PermissionService {
	PermissionService({
		FlutterLocalNotificationsPlugin? plugin,
		MethodChannel? channel,
		TargetPlatform? platform,
		bool? isWeb,
	}) : _plugin = plugin ?? NotificationService().plugin,
			 _channel = channel ?? const MethodChannel('nuvora/notification_permissions'),
			 _platform = platform ?? defaultTargetPlatform,
			 _isWeb = isWeb ?? kIsWeb;

	final FlutterLocalNotificationsPlugin _plugin;
	final MethodChannel _channel;
	final TargetPlatform _platform;
	final bool _isWeb;

	bool get _supported =>
			!_isWeb && (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

	Future<NotificationPermissionStatus> status() async {
		if (!_supported) return NotificationPermissionStatus.unsupported;
		try {
			final value = await _channel.invokeMethod<String>('status');
			return NotificationPermissionStatus.values.firstWhere(
				(status) => status.name == value,
				orElse: () => throw const NotificationPermissionException('Unknown permission status'),
			);
		} catch (error) {
			throw NotificationPermissionException('Could not check notification permission: $error');
		}
	}

	bool canRequest(NotificationPermissionStatus status) =>
			status == NotificationPermissionStatus.notDetermined ||
			status == NotificationPermissionStatus.denied ||
			status == NotificationPermissionStatus.unknown;

	Future<NotificationPermissionStatus> request() async {
		final current = await status();
		if (!canRequest(current)) return current;
		try {
			if (_platform == TargetPlatform.android) {
				final android = _plugin.resolvePlatformSpecificImplementation<
						AndroidFlutterLocalNotificationsPlugin>();
				if (android == null) throw StateError('Android notification plugin unavailable');
				await android.requestNotificationsPermission();
				await _channel.invokeMethod<void>('afterRequest');
			} else {
				final ios = _plugin.resolvePlatformSpecificImplementation<
						IOSFlutterLocalNotificationsPlugin>();
				if (ios == null) throw StateError('iOS notification plugin unavailable');
				await ios.requestPermissions(alert: true, badge: true, sound: true);
			}
			return await status();
		} catch (error) {
			throw NotificationPermissionException('Could not request notification permission: $error');
		}
	}

	Future<bool> openSettings() async {
		if (!_supported) return false;
		try {
			final opened = await _channel.invokeMethod<bool>('openSettings');
			if (opened == null) {
				throw const NotificationPermissionException('No response from system settings');
			}
			return opened;
		} catch (error) {
			throw NotificationPermissionException('Could not open system settings: $error');
		}
	}
}

final permissionServiceProvider = Provider<PermissionService>((ref) => PermissionService());

final notificationPermissionProvider = FutureProvider<NotificationPermissionStatus>((ref) {
	return ref.read(permissionServiceProvider).status();
});
