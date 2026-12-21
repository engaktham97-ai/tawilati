import 'package:flutter/material.dart';

import '../repository.dart';
import '../theme.dart';
import 'bookings_screen.dart';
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
        // للتجربة فقط: بالنسخة الحقيقية تظهر لأصحاب الصلاحية
        ListTile(
          leading: const Icon(Icons.store),
          title: const Text('شاشة المطعم'),
          onTap: () => push(context, 'طلبات المطعم',
              () => BookingsScreen(repo: repo, forOwner: true)),
        ),
        ListTile(
          leading: const Icon(Icons.group),
          title: const Text('المطاعم المشتركة'),
          onTap: () => push(
              context, 'الإدارة', () => SubscribersScreen(repo: repo)),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onLeave,
          child: Text(user == null ? 'تسجيل الدخول' : 'تسجيل الخروج'),
        ),
      ],
    );
  }
}
