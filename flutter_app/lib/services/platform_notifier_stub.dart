import 'package:flutter/services.dart';

Future<void> triggerPlatformNotification(String title, String body) async {
  try {
    await SystemSound.play(SystemSoundType.alert);
    await HapticFeedback.mediumImpact();
  } catch (_) {
    // Ignore on platforms where system sound isn't available
  }
}

Future<bool> requestPlatformNotificationPermission() async => true;
