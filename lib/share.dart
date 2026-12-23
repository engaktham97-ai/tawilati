import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';

/// رقم سوري محلي (09...) إلى الصيغة الدولية.
String _international(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.startsWith('0') ? '963${digits.substring(1)}' : digits;
}

Future<void> _launch(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('ما قدرنا نفتح التطبيق')));
  }
}

/// بدون رقم يختار المستخدم جهة الاتصال بنفسه.
Future<void> openWhatsApp(BuildContext context, String text,
    [String? phone]) {
  final path = phone == null ? '' : _international(phone);
  return _launch(context, Uri.https('wa.me', '/$path', {'text': text}));
}

Future<void> callPhone(BuildContext context, String phone) =>
    _launch(context, Uri(scheme: 'tel', path: phone));

Future<void> openLink(BuildContext context, String url) =>
    _launch(context, Uri.parse(url));

String requestText(Request r) => [
      '${r.title} رقم ${r.number} - ${r.venue.name}',
      'الاسم: ${r.name}',
      'الهاتف: ${r.phone}',
      for (final d in r.details) '${d[0]}: ${d[1]}',
      if (r.note.isNotEmpty) 'ملاحظة: ${r.note}',
      if (r is Order && r.location.isNotEmpty) 'الموقع: ${r.location}',
    ].join('\n');
