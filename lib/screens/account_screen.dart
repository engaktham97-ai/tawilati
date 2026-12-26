import 'package:flutter/material.dart';

import '../appearance.dart';
import 'inner.dart';
import '../repository.dart';
import '../theme.dart';
import '../ui.dart';
import '../verification.dart';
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

  Widget row(IconData icon, String title, VoidCallback onTap,
          {String? value, Color color = gold, Widget? trailing}) =>
      ListTile(
        dense: true,
        leading: Icon(icon, color: color, size: 22),
        title: Text(title,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color == gold ? fg : color)),
        trailing: trailing ??
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value != null)
                  Text(value,
                      style: const TextStyle(color: muted, fontSize: 12)),
                const Icon(Icons.chevron_right, color: muted, size: 20),
              ],
            ),
        onTap: onTap,
      );

  /// كل خيار ببطاقة ضبابية لحاله.
  Widget group(List<Widget> rows) =>
      Column(children: [for (final r in rows) FrostCard(child: r)]);

  Widget tag(String text) =>
      Text(text, style: const TextStyle(color: gold, fontSize: 11));

  Widget label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
      children: [
        FrostCard(
            child: InkWell(
              onTap: () => openScreen(context, ProfileScreen(repo: repo)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Avatar(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(user?.name ?? 'ضيف',
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700)),
                                  VerifyBadge(repo.myBadge),
                                  if (role != null) tag(role),
                                ],
                              ),
                              Text(user?.phone ?? 'لم تسجّل الدخول',
                                  style: const TextStyle(
                                      color: muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: muted),
                      ],
                    ),
                    const Divider(color: line, height: 20),
                    const Row(
                      children: [
                        Icon(Icons.edit_square, size: 18, color: muted),
                        SizedBox(width: 8),
                        Text('الحساب الشخصي • المعلومات الشخصية',
                            style: TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        if (repo.isAdmin || repo.manages || repo.isDriver) ...[
          label('لوحات التحكم'),
          group([
            if (repo.isAdmin)
              row(Icons.shield_outlined, 'مدير التطبيق', () {
                openRole(context, repo, 'مدير التطبيق',
                    (_) => AdminScreen(repo: repo));
              }),
            if (repo.manages)
              row(Icons.storefront_outlined, 'مدير المطعم / المنشأة', () {
                openScreen(context, ManagerPanel(repo: repo));
              }),
            if (repo.isAdmin || repo.isDriver)
              row(Icons.delivery_dining, 'الدليفري والتوصيل', () {
                openScreen(context, DriverPanel(repo: repo));
              }),
            if (repo.isAdmin)
              row(Icons.person_outline, 'المستخدم (رؤية الزبون)',
                  () => openScreen(context, CustomerView(repo: repo)),
                  trailing: Switch(
                      value: false,
                      onChanged: (_) => openScreen(
                          context, CustomerView(repo: repo)))),
          ]),
        ],
        label('الإعدادات العامة'),
        group([
          if (user != null && !repo.isAdmin)
            row(
                Icons.verified_user_outlined,
                'توثيق الحساب',
                () => openPage(
                    context, 'توثيق الحساب', VerificationPage(repo: repo)),
                value: statusNames[repo.verification?['status']] ??
                    'غير موثّق'),
          row(Icons.location_on_outlined, 'موقعي (GPS)',
              () => openScreen(context, LocationPage(repo: repo)),
              value: repo.picked != null
                  ? 'محدد'
                  : repo.position == null
                      ? 'غير مفعّل'
                      : 'GPS'),
        ]),
        label('المساعدة والأمان'),
        group([
          row(Icons.chat_bubble_outline, 'المساعدة والدعم الفني',
              () => openPage(context, 'المساعدة', const HelpPage())),
          row(Icons.warning_amber, 'شكاوى وملاحظات', () {
            openPage(context, 'شكاواي', MessagePage(repo: repo));
          }),
          row(Icons.shield_outlined, 'سياسة الخصوصية',
              () => openPage(context, 'سياسة الخصوصية', const PrivacyPage())),
        ]),
        const SizedBox(height: 14),
        group([
          row(user == null ? Icons.login : Icons.logout,
              user == null ? 'تسجيل الدخول' : 'تسجيل الخروج', onLeave,
              color: red),
        ]),
        
        const SizedBox(height: 22),
        group([
          row(
              Icons.storefront_outlined,
              'انضم إلينا: سجّل مطعمك أو كافيهك',
              () => openPage(context, 'انضم إلينا',
                  MessagePage(repo: repo, kind: 'join'))),
        ]),
        const SizedBox(height: 12),
        group([
          row(Icons.two_wheeler, 'اشتغل معنا دليفري', () {
            openPage(
                context, 'دليفري', MessagePage(repo: repo, kind: 'driver'));
          }),
        ]),
        const SizedBox(height: 24),
      ],
    );
  }
}
