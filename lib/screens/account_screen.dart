import 'package:flutter/material.dart';

import '../appearance.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bookings_screen.dart';
import 'menu_editor.dart';
import 'settings_pages.dart';
import 'stats_screen.dart';
import 'subscribers_screen.dart';

/// صفحة الإعدادات.
class AccountScreen extends StatelessWidget {
  final Repository repo;
  final VoidCallback onLeave;
  const AccountScreen({super.key, required this.repo, required this.onLeave});

  void push(BuildContext context, String title, Widget Function() page) =>
      openPage(context, title,
          ListenableBuilder(listenable: repo, builder: (_, __) => page()));

  Widget badge(IconData icon, Color color) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withAlpha(32),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      );

  Widget row(IconData icon, Color color, String title, VoidCallback onTap) =>
      ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: badge(icon, color),
        title:
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.chevron_right, color: muted),
        onTap: onTap,
      );

  Widget group(List<Widget> rows) => Container(
        decoration: cardBox(),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  const Divider(
                      height: 1, indent: 16, endIndent: 16, color: line),
                rows[i],
              ],
            ],
          ),
        ),
      );

  Widget label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Text(text, style: const TextStyle(color: muted)),
      );

  Widget mode(IconData icon, String title, ThemeMode value) {
    final on = appearance.value == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setAppearance(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: on ? gold.withAlpha(30) : Colors.transparent,
            border: Border.all(
                color: on ? gold.withAlpha(90) : Colors.transparent),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(icon, color: on ? gold : muted, size: 28),
              const SizedBox(height: 6),
              Text(title, style: TextStyle(color: on ? gold : muted)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = repo.user;
    const blue = Color(0xFF2F7FE0);
    const red = Color(0xFFD64545);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        group([
          ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: gold, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.person, color: Colors.white),
            ),
            title: const Text('الحساب الشخصي',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            subtitle: const Text('المعلومات الشخصية',
                style: TextStyle(color: muted)),
            trailing: const Icon(Icons.chevron_right, color: muted),
            onTap: () => push(
                context, 'الحساب الشخصي', () => ProfilePage(repo: repo)),
          ),
        ]),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        if (repo.manages) ...[
          label('إدارة المحل'),
          group([
            row(Icons.store, gold, 'شاشة المطعم', () {
              push(context, 'طلبات المطعم',
                  () => BookingsScreen(repo: repo, forOwner: true));
            }),
            row(Icons.menu_book, gold, 'تعديل المينيو والأسعار', () {
              push(context, 'تعديل المينيو', () => MenuEditor(repo: repo));
            }),
            if (repo.isAdmin)
              row(Icons.bar_chart, gold, 'إحصائيات', () {
                push(context, 'إحصائيات', () => StatsScreen(repo: repo));
              }),
            if (repo.isAdmin)
              row(Icons.group, gold, 'المطاعم المشتركة', () {
                push(context, 'الإدارة', () => SubscribersScreen(repo: repo));
              }),
            if (repo.isAdmin)
              row(Icons.inbox, gold, 'رسائل الزبائن', () {
                openPage(context, 'رسائل الزبائن', InboxPage(repo: repo));
              }),
          ]),
        ],
        label('المساعدة والدعم الفني'),
        group([
          row(Icons.help_outline, blue, 'المساعدة والدعم الفني',
              () => openPage(context, 'المساعدة', const HelpPage())),
          row(
              Icons.send,
              blue,
              'إشعارات تيليغرام',
              () => openPage(
                  context,
                  'إشعارات تيليغرام',
                  const SoonPage(
                      icon: Icons.send,
                      title: 'قريباً',
                      text: 'إشعارات تيليغرام لسا ما تفعّلت'))),
          row(
              Icons.local_activity_outlined,
              red,
              'تذاكري',
              () => openPage(
                  context,
                  'تذاكري',
                  const SoonPage(
                      icon: Icons.local_activity_outlined,
                      title: 'لا توجد تذاكر',
                      text: 'تذاكر الفعاليات لسا ما انضافت'))),
          row(Icons.support_agent, const Color(0xFFE0903A), 'شكاواي', () {
            openPage(context, 'شكاواي', MessagePage(repo: repo));
          }),
          row(Icons.shield_outlined, const Color(0xFF2E9E62),
              'سياسة الخصوصية',
              () => openPage(context, 'سياسة الخصوصية', const PrivacyPage())),
        ]),
        label('اللغة'),
        group([
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: badge(Icons.language, const Color(0xFF7C4DD6)),
            title: const Text('اللغة',
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('العربية', style: TextStyle(color: muted)),
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 36)),
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('الإنكليزية قريباً'))),
              child: const Text('EN'),
            ),
          ),
        ]),
        label('المظهر'),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: cardBox(),
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: appearance,
            builder: (_, __, ___) => Row(
              children: [
                mode(Icons.contrast, 'النظام', ThemeMode.system),
                mode(Icons.light_mode_outlined, 'فاتح', ThemeMode.light),
                mode(Icons.dark_mode_outlined, 'داكن', ThemeMode.dark),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        group([
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: badge(user == null ? Icons.login : Icons.logout, red),
            title: Text(user == null ? 'تسجيل الدخول' : 'تسجيل الخروج',
                style: const TextStyle(
                    color: red, fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right, color: red),
            onTap: onLeave,
          ),
        ]),
        const SizedBox(height: 22),
        InkWell(
          onTap: () => openPage(
              context, 'انضم إلينا', MessagePage(repo: repo, join: true)),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  colors: [Color(0xFF34587D), Color(0xFF4F7FAB)]),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0x33FFFFFF),
                    child: Icon(Icons.storefront, color: Colors.white)),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('انضم إلينا',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold)),
                      Text('سجّل مطعمك أو كافيهك في Booking Advisor',
                          style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
