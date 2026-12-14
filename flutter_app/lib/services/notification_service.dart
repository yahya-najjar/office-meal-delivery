import 'platform_notifier_stub.dart'
    if (dart.library.js_interop) 'platform_notifier_web.dart';

class NotificationService {
  static Future<void> notifyNewOrder({
    required String title,
    required String body,
  }) async {
    await triggerPlatformNotification(title, body);
  }

  static Future<bool> requestPermission() async {
    return requestPlatformNotificationPermission();
  }
}
