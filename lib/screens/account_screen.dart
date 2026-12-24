import 'package:flutter/material.dart';

import 'appearance_page.dart';
import '../repository.dart';
import '../theme.dart';
import '../ui.dart';
import 'role_screens.dart';
import 'settings_pages.dart';

/// صفحة الإعدادات.
class AccountScreen extends StatelessWidget {
  final Repository repo;
  final VoidCallback onLeave;
  final VoidCallback onUser; // يرجع المدير لواجهة الزبون
  const AccountScreen(
      {super.key,
      required this.repo,
      required this.onLeave,
      required this.onUser});

  void push(BuildContext context, String title, Widget Function() page) =>
      openPage(context, title,
          ListenableBuilder(listenable: repo, builder: (_, __) => page()));

  Widget row(IconData icon, String title, VoidCallback onTap,
          {String? value, Color color = gold}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: cardBox(),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Icon(icon, color: color),
            title: Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color == gold ? fg : color)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value != null)
                  Text(value, style: const TextStyle(color: muted)),
                const Icon(Icons.chevron_right, color: muted),
              ],
            ),
            onTap: onTap,
          ),
        ),
      );

  Widget label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  void chooseArea(BuildContext context) => showDialog<void>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: const Text('منطقتك'),
          children: [
            for (final a in Repository.areas)
              SimpleDialogOption(
                onPressed: () {
                  repo.chooseArea(a);
                  Navigator.of(dialog).pop();
                },
                child: Text(a),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final user = repo.user;
    const red = Color(0xFFD64545);
    final role = repo.isAdmin
        ? 'مدير التطبيق'
        : repo.manages
            ? 'مدير مطعم'
            : repo.isDriver
                ? 'دليفري'
                : null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: cardBox(),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: const Avatar(),
              title: Text(user?.name ?? 'ضيف',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              subtitle: Text(
                  '${role == null ? '' : '$role · '}الحساب الشخصي',
                  style: const TextStyle(color: gold, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: muted),
              onTap: () => push(
                  context, 'الحساب والخصوصية والدعم', () => ProfilePage(repo: repo)),
            ),
          ),
        ),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        if (repo.isAdmin || repo.manages || repo.isDriver) ...[
          label('لوحات التحكم'),
          if (repo.isAdmin)
            row(Icons.admin_panel_settings, 'مدير التطبيق', () {
              openRole(context, repo, 'مدير التطبيق',
                  (_) => AdminScreen(repo: repo));
            }),
          if (repo.manages)
            row(Icons.storefront, 'مدير المطعم', () {
              openRole(context, repo, 'لوحة التحكم والإدارة',
                  (_) => ManagerScreen(repo: repo));
            }),
          if (repo.isAdmin || repo.isDriver)
            row(Icons.delivery_dining, 'الدليفري والتوصيل', () {
              openRole(context, repo, 'الدليفري',
                  (_) => DriverScreen(repo: repo));
            }),
          if (repo.isAdmin)
            row(Icons.person_pin, 'المستخدم (رؤية الزبون)', onUser),
        ],
        label('المظهر والتخصيص'),
        row(Icons.palette_outlined, 'اللغة والمظهر والخلفيات', () {
          openPage(context, 'اللغة والمظهر والخلفيات', const AppearancePage());
        }),
        row(Icons.location_on, 'الموقع والمنطقة', () => chooseArea(context),
            value: repo.homeArea ?? 'اختر'),
        label('المساعدة والأمان'),
        row(Icons.help_outline, 'المساعدة والدعم الفني',
            () => openPage(context, 'المساعدة', const HelpPage())),
        row(
            Icons.send,
            'إشعارات تيليغرام',
            () => openPage(
                context,
                'إشعارات تيليغرام',
                const SoonPage(
                    icon: Icons.send,
                    title: 'قريباً',
                    text: 'إشعارات تيليغرام لسا ما تفعّلت'))),
        row(Icons.warning_amber, 'شكاوى وملاحظات', () {
          openPage(context, 'شكاواي', MessagePage(repo: repo));
        }),
        row(Icons.shield_outlined, 'سياسة الخصوصية',
            () => openPage(context, 'سياسة الخصوصية', const PrivacyPage())),
        const SizedBox(height: 14),
        row(user == null ? Icons.login : Icons.logout,
            user == null ? 'تسجيل الدخول' : 'تسجيل الخروج', onLeave,
            color: red),
        
        const SizedBox(height: 22),
        InkWell(
          onTap: () => openPage(
              context, 'انضم إلينا', MessagePage(repo: repo, kind: 'join')),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  colors: [Color(0xFF3A3020), Color(0xFF6B5730)]),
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
        const SizedBox(height: 12),
        row(Icons.two_wheeler, 'اشتغل معنا دليفري', () {
          openPage(context, 'دليفري', MessagePage(repo: repo, kind: 'driver'));
        }),
        const SizedBox(height: 24),
      ],
    );
  }
}
