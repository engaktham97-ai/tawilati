import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bookings_screen.dart';
import 'menu_editor.dart';
import 'stats_screen.dart';
import 'subscribers_screen.dart';

class AccountScreen extends StatelessWidget {
  final Repository repo;
  final VoidCallback onLeave;
  const AccountScreen({super.key, required this.repo, required this.onLeave});

  void push(BuildContext context, String title, Widget Function() page) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title), backgroundColor: bg),
          body: ListenableBuilder(
              listenable: repo, builder: (_, __) => page()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = repo.user;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(user?.name ?? 'ضيف',
            style: Theme.of(context).textTheme.headlineMedium),
        Text(user?.phone ?? 'لم تسجّل الدخول',
            style: const TextStyle(color: muted)),
        const SizedBox(height: 16),
        if (user != null)
          LoyaltyCard(repo.myRequests
              .whereType<Order>()
              .where((o) =>
                  o.phone == user.phone && o.status == BookingStatus.delivered)
              .length),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        ListTile(
          leading: const Icon(Icons.badge),
          title: const Text('معرّف هذا الجهاز'),
          subtitle: SelectableText(repo.uid ?? 'غير متصل'),
        ),
        if (repo.manages) ListTile(
          leading: const Icon(Icons.store),
          title: const Text('شاشة المطعم'),
          onTap: () => push(context, 'طلبات المطعم',
              () => BookingsScreen(repo: repo, forOwner: true)),
        ),
        if (repo.manages)
          ListTile(
            leading: const Icon(Icons.menu_book),
            title: const Text('تعديل المينيو والأسعار'),
            onTap: () => push(
                context, 'تعديل المينيو', () => MenuEditor(repo: repo)),
          ),
        if (repo.isAdmin)
          ListTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('إحصائيات'),
            onTap: () => push(
                context, 'إحصائيات', () => StatsScreen(repo: repo)),
          ),
        if (repo.isAdmin) ListTile(
          leading: const Icon(Icons.group),
          title: const Text('المطاعم المشتركة'),
          onTap: () => push(
              context, 'الإدارة', () => SubscribersScreen(repo: repo)),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onLeave,
          icon: Icon(user == null ? Icons.login : Icons.logout),
          label: Text(user == null ? 'تسجيل الدخول' : 'تسجيل الخروج'),
        ),
      ],
    );
  }
}
