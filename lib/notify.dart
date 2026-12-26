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

/// ينادي [open] لما يضغط المستخدم على إشعار من إشعارات التلفون.
Future<void> onNotificationTap(void Function() open) async {
  _channel.setMethodCallHandler((call) async {
    if (call.method == 'inbox') open();
  });
  try {
    if (await _channel.invokeMethod<bool>('launched') == true) open();
  } catch (_) {}
}
