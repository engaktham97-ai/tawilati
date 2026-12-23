import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'bookings_screen.dart';

/// حالة طلباتي، وللمدير وصاحب المحل الطلبات التي تنتظر الرد.
class NotificationsScreen extends StatelessWidget {
  final Repository repo;
  const NotificationsScreen({super.key, required this.repo});

  Widget tile(BuildContext context, IconData icon, String title, String text,
          bool owner) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(title),
          subtitle: Text(text),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(backgroundColor: bg),
              body: ListenableBuilder(
                listenable: repo,
                builder: (_, __) =>
                    BookingsScreen(repo: repo, forOwner: owner),
              ),
            ),
          )),
        ),
      );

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
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (waiting.isEmpty && mine.isEmpty)
                  const Center(child: Text('لا توجد إشعارات')),
                for (final r in waiting.reversed)
                  tile(
                      context,
                      Icons.notifications_active,
                      '${r.title} جديد من ${r.name}',
                      '${r.venue.name} · بانتظار ردك',
                      true),
                for (final r in mine)
                  tile(
                      context,
                      Icons.receipt_long,
                      '${r.title} رقم ${r.number}',
                      '${r.venue.name} · ${r.status.label}',
                      false),
              ],
            );
          },
        ),
      );
}
