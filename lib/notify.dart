import 'package:flutter/services.dart';

const _channel = MethodChannel('app/notify');

Future<void> askNotifications() async {
  try {
    await _channel.invokeMethod<bool>('ask');
  } catch (_) {}
}

Future<void> showNotification(String title, String text) async {
  try {
    await _channel.invokeMethod<void>('show', {'title': title, 'text': text});
  } catch (_) {}
}
