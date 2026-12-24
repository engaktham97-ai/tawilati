import 'package:flutter/material.dart';

import '../appearance.dart';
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

  /// صفوف داخل بطاقة واحدة بينها خطوط.
  Widget group(List<Widget> rows) => Container(
        decoration: cardBox(),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: line),
                rows[i],
              ],
            ],
          ),
        ),
      );

  Widget segment(ThemeMode value, IconData icon, String title) {
    final on = appearance.value == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setAppearance(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: on ? gold : Colors.transparent),
            boxShadow: [
              if (on) BoxShadow(color: gold.withAlpha(50), blurRadius: 10),
            ],
            color: on ? brand : Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: on ? gold : muted),
              const SizedBox(width: 6),
              Text(title,
                  style: TextStyle(fontSize: 13, color: on ? gold : muted)),
            ],
          ),
        ),
      ),
    );
  }

  static const scenes = {
    'auto': '✨ تلقائي',
    'snow': '❄️ ثلج',
    'rain': '🌧️ مطر',
    'petals': '🌸 ورد',
    'leaves': '🍁 خريف',
    'lanterns': '🏮 فوانيس',
    'steam': '☕ قهوة',
    'none': '🚫 إيقاف',
  };

  Widget looks() => Container(
        padding: const EdgeInsets.all(12),
        decoration: cardBox(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('المظهر',
                style: TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: appearance,
              builder: (_, __, ___) => Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: bg2,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: line),
                ),
                child: Row(
                  children: [
                    segment(ThemeMode.dark, Icons.dark_mode_outlined, 'ليلي'),
                    segment(
                        ThemeMode.light, Icons.light_mode_outlined, 'فاتح'),
                    segment(
                        ThemeMode.system, Icons.settings_outlined, 'النظام'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('الخلفية المتحركة',
                style: TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 6),
            ValueListenableBuilder<String>(
              valueListenable: backdrop,
              builder: (_, chosen, __) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final e in scenes.entries)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(e.value,
                              style: const TextStyle(fontSize: 12)),
                          showCheckmark: false,
                          shape: const StadiumBorder(),
                          selected: chosen == e.key,
                          selectedColor: brand,
                          onSelected: (_) => setBackdrop(e.key),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
            color: brand, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: gold, fontSize: 10)),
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
            child: InkWell(
              onTap: () => push(context, 'الحساب والخصوصية والدعم',
                  () => ProfilePage(repo: repo)),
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
        ),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        if (repo.isAdmin || repo.manages || repo.isDriver) ...[
          Row(
            children: [
              label('لوحات التحكم'),
              tag('لوحات التحكم'),
            ],
          ),
          group([
            if (repo.isAdmin)
              row(Icons.shield_outlined, 'مدير التطبيق', () {
                openRole(context, repo, 'مدير التطبيق',
                    (_) => AdminScreen(repo: repo));
              }),
            if (repo.manages)
              row(Icons.storefront_outlined, 'مدير المطعم / المنشأة', () {
                openRole(context, repo, 'لوحة التحكم والإدارة',
                    (_) => ManagerScreen(repo: repo));
              }),
            if (repo.isAdmin || repo.isDriver)
              row(Icons.delivery_dining, 'الدليفري والتوصيل', () {
                openRole(context, repo, 'الدليفري',
                    (_) => DriverScreen(repo: repo));
              }),
            if (repo.isAdmin)
              row(Icons.person_outline, 'المستخدم (رؤية الزبون)', onUser,
                  trailing: Switch(value: false, onChanged: (_) => onUser())),
          ]),
        ],
        label('المظهر والتخصيص'),
        looks(),
        label('اللغة والإعدادات العامة'),
        group([
          row(Icons.language, 'اللغة', () {
            openPage(
                context, 'اللغة والمظهر والخلفيات', const AppearancePage());
          }, value: 'العربية (EN)'),
          row(Icons.location_on_outlined, 'الموقع والمنطقة',
              () => chooseArea(context),
              value: repo.homeArea ?? 'درعا، الحراك'),
        ]),
        label('المساعدة والأمان'),
        group([
          row(Icons.chat_bubble_outline, 'المساعدة والدعم الفني',
              () => openPage(context, 'المساعدة', const HelpPage())),
          row(
              Icons.send_outlined,
              'إشعارات تيليجرام',
              () => openPage(
                  context,
                  'إشعارات تيليجرام',
                  const SoonPage(
                      icon: Icons.send,
                      title: 'قريباً',
                      text: 'إشعارات تيليجرام لسا ما تفعّلت'))),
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
