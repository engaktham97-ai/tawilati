import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'bookings_screen.dart';
import 'inner.dart' show DriverPanel, openScreen;

/// حالة طلباتي، وللمدير وصاحب المحل الطلبات التي تنتظر الرد.
class NotificationsScreen extends StatelessWidget {
  final Repository repo;
  const NotificationsScreen({super.key, required this.repo});

  Widget tile(BuildContext context, IconData icon, String title, String text,
          VoidCallback open) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(title),
          subtitle: Text(text),
          trailing: const Icon(Icons.chevron_right, color: muted),
          onTap: open,
        ),
      );

  void openRequest(BuildContext context, Request r, bool owner) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              RequestPage(repo: repo, request: r, forOwner: owner)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: const Text('الإشعارات'), backgroundColor: bg),
        body: ListenableBuilder(
          listenable: repo,
          builder: (context, _) {
            final waiting = repo.manages
                ? repo.managedRequests
                    .where((r) => r.status == BookingStatus.pending)
                    .toList()
                : <Request>[];
            final mine = repo.myRequests.reversed.toList();
            // طلبات التوصيل المرسلة للدليفري ولسا ما خلصت
            final driving = repo.requests
                .whereType<Order>()
                .where((o) =>
                    repo.isDriver &&
                    o.driver == repo.uid &&
                    BookingsScreen.upcoming(o))
                .toList();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (waiting.isEmpty && mine.isEmpty && driving.isEmpty)
                  const Center(child: Text('لا توجد إشعارات')),
                for (final o in driving.reversed)
                  tile(
                      context,
                      Icons.delivery_dining,
                      'طلب توصيل رقم ${o.number} إلك',
                      '${o.venue.name} · ${o.statusText}',
                      () => openScreen(context, DriverPanel(repo: repo))),
                for (final r in waiting.reversed)
                  tile(
                      context,
                      Icons.notifications_active,
                      '${r.title} جديد من ${r.name}',
                      '${r.venue.name} · بانتظار ردك',
                      () => openRequest(context, r, true)),
                for (final r in mine)
                  tile(
                      context,
                      Icons.receipt_long,
                      '${r.title} رقم ${r.number}',
                      '${r.venue.name} · ${r.statusText}',
                      () => openRequest(context, r, false)),
              ],
            );
          },
        ),
      );
}
