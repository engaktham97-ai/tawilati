import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../notify.dart';
import '../theme.dart';
import '../widgets.dart';

/// تظهر مرة واحدة بعد التثبيت.
class PermissionsScreen extends StatefulWidget {
  final VoidCallback onDone;
  const PermissionsScreen({super.key, required this.onDone});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool busy = false;

  Future<void> allow() async {
    setState(() => busy = true);
    await askNotifications();
    try {
      await Geolocator.requestPermission();
    } catch (_) {}
    widget.onDone();
  }

  Widget row(IconData icon, String title, String text) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold, size: 32),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(text),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 30),
              Text('قبل ما نبلّش',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              FadeSlideIn(
                index: 1,
                child: row(Icons.notifications_active, 'الإشعارات',
                    'لنخبرك لما يتأكد حجزك أو يطلع طلبك'),
              ),
              FadeSlideIn(
                index: 3,
                child: row(Icons.location_on, 'الموقع',
                    'لنرتّبلك الكافيهات والمطاعم الأقرب إلك'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : allow,
                icon: const Icon(Icons.check),
                label: const Text('السماح'),
              ),
              TextButton(
                  onPressed: busy ? null : widget.onDone,
                  child: const Text('لاحقاً')),
            ],
          ),
        ),
      );
}
