import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _nativeChannel = MethodChannel('meal_delivery/notifications');

Future<void> triggerPlatformNotification(String title, String body) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await _nativeChannel.invokeMethod<void>('showNotification', {
        'title': title,
        'body': body,
      });
    } catch (_) {
      // Fallback below
    }
  }
  try {
    await SystemSound.play(SystemSoundType.alert);
    await HapticFeedback.mediumImpact();
  } catch (_) {
    // Ignore on platforms where system sound isn't available
  }
}

Future<bool> requestPlatformNotificationPermission() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final granted =
          await _nativeChannel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }
  return true;
}
