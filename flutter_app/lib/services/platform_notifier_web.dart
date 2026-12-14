import 'dart:js_interop';

@JS('mealDeliveryNotify')
external void _jsMealDeliveryNotify(JSString title, JSString body);

@JS('mealDeliveryRequestNotifPermission')
external JSPromise<JSBoolean> _jsRequestPermission();

Future<void> triggerPlatformNotification(String title, String body) async {
  try {
    _jsMealDeliveryNotify(title.toJS, body.toJS);
  } catch (_) {
    // Ignore if JS helper isn't present
  }
}

Future<bool> requestPlatformNotificationPermission() async {
  try {
    final granted = await _jsRequestPermission().toDart;
    return granted.toDart;
  } catch (_) {
    return false;
  }
}
