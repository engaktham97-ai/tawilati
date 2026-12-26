import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../appearance.dart';
import '../main.dart' show BottomBar;
import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../ui.dart';
import '../verification.dart';
import '../voice.dart';
import '../widgets.dart';
import 'bookings_screen.dart';
import 'delivery_screens.dart';
import 'map_pick.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'menu_editor.dart';
import 'role_screens.dart';
import 'settings_pages.dart' show openPage;
import 'sheets.dart';

const _green = success;
const _red = danger;

void openScreen(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

/// هيكل الصفحات الداخلية: رأس بزر رجوع وعنوان وتاج، وشريط سفلي.
class PageShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  final int tab;
  const PageShell(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.children,
      this.actions = const [],
      this.tab = 4});

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: line.withAlpha(120))),
                ),
                child: Row(
                  children: [
                    SquareButton(
                        icon: Icons.arrow_back,
                        onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 6),
                              const Crown(size: 18),
                            ],
                          ),
                          Text(subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: muted, fontSize: 11)),
                        ],
                      ),
                    ),
                    for (final a in actions) ...[const SizedBox(width: 8), a],
                  ],
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (context) => ListView(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      for (final (i, c) in children.indexed)
                        FadeSlideIn(index: i, child: c),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomBar(
          index: tab,
          onTap: (i) {
            Navigator.of(context).popUntil((r) => r.isFirst);
            tabRequest.value = i;
          },
        ),
      );
}

class Panel extends StatelessWidget {
  final Widget child;
  final bool glow;
  const Panel({super.key, required this.child, this.glow = false});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: glow
            ? cardBox().copyWith(
                border: Border.all(color: neonColor, width: 1.4),
                boxShadow: neonShadow,
              )
            : cardBox(),
        child: Material(type: MaterialType.transparency, child: child),
      );
}

class GoldWide extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const GoldWide(
      {super.key,
      required this.label,
      required this.onTap,
      this.icon = Icons.check});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x00000000)),
          boxShadow: neonShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: bg, size: 20),
                  const SizedBox(width: 8),
                  Text(label,
                      style: const TextStyle(
                          color: bg, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// سطر بمفتاح تشغيل. بدون [onChanged] الميزة لسا ما انعملت.
class SwitchLine extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const SwitchLine(
      {super.key, required this.title, this.value = false, this.onChanged});

  @override
  Widget build(BuildContext context) => SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: const TextStyle(fontSize: 13)),
        subtitle: onChanged == null
            ? const Text('قريباً', style: TextStyle(color: muted, fontSize: 11))
            : null,
        value: value,
        activeColor: Colors.white,
        activeTrackColor: gold,
        onChanged: onChanged,
      );
}

Widget _badge(String text, {Color color = gold}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        border: Border.all(color: color.withAlpha(90)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 11)),
    );

Widget _title(String text, [Widget? side]) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700))),
          if (side != null) side,
        ],
      ),
    );

/// الحساب الشخصي.
class ProfileScreen extends StatelessWidget {
  final Repository repo;
  const ProfileScreen({super.key, required this.repo});

  Future<void> photo() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 400, imageQuality: 70);
    if (file == null) return;
    await repo.setPhoto(base64Encode(await file.readAsBytes()));
  }

  Future<void> edit(BuildContext context) async {
    final user = repo.user;
    if (user == null) {
      openScreen(context, LoginScreen(repo: repo));
      return;
    }
    var name = user.name;
    var phone = user.phone;
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('تعديل المعلومات'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              decoration: const InputDecoration(labelText: 'الاسم الكامل'),
              onChanged: (v) => name = v,
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'رقم الهاتف'),
              onChanged: (v) => phone = v,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (save != true || name.trim().isEmpty) return;
    final error = await repo.updateProfile(name.trim(), phone.trim());
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error ?? 'انحفظ')));
    }
  }

  Future<void> remove(BuildContext context) async {
    var password = '';
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('حذف الحساب نهائياً'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'رح ينحذف حسابك وحجوزاتك وطلباتك ورسائلك، وما فيك ترجّعهن.'),
            const SizedBox(height: 10),
            TextField(
              obscureText: true,
              decoration: const InputDecoration(labelText: 'كلمة المرور'),
              onChanged: (v) => password = v,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: const Text('تراجع')),
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('احذف', style: TextStyle(color: _red))),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await repo.deleteAccount(password);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'انحذف حسابك')));
    // الرجوع لشاشة الدخول بيصير من الصفحة الأساسية
  }

  Widget info(IconData icon, String label, String value, [Widget? side]) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg.withAlpha(90),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: line),
        ),
        child: Row(
          children: [
            Icon(icon, color: gold, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(color: muted, fontSize: 11)),
                  Text(value,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (side != null) side,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final user = repo.user;
          final account = FirebaseAuth.instance.currentUser;
          final joined = account?.metadata.creationTime;
          final role = repo.isAdmin
              ? 'مدير التطبيق • Admin'
              : repo.manages
                  ? 'مدير مطعم'
                  : repo.isDriver
                      ? 'دليفري'
                      : 'زبون';
          final names = (user?.name ?? 'ضيف').split(' ');
          return PageShell(
            title: 'الحساب الشخصي',
            subtitle: 'بوكينج أدفايزور • إدارة الملف',
            actions: [
              if (user != null)
                SquareButton(
                    icon: Icons.logout,
                    onTap: repo.logout),
            ],
            children: [
              Column(
                children: [
                  GestureDetector(onTap: photo, child: const Avatar(size: 104)),
                  const SizedBox(height: 6),
                  ActionChip(
                    avatar: const Icon(Icons.photo_camera,
                        size: 16, color: gold),
                    label: const Text('تعديل الصورة',
                        style: TextStyle(color: gold, fontSize: 12)),
                    shape: const StadiumBorder(),
                    onPressed: photo,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: names.first),
                            if (names.length > 1)
                              TextSpan(
                                  text: ' ${names.skip(1).join(' ')}',
                                  style: const TextStyle(color: gold)),
                          ]),
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700),
                        ),
                      ),
                      VerifyBadge(repo.myBadge, size: 22),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _badge('🛡️ $role'),
                  if (user != null && !repo.isAdmin)
                    TextButton(
                      onPressed: () => openPage(context, 'توثيق الحساب',
                          VerificationPage(repo: repo)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusChip(
                              repo.verification?['status'] as String?),
                          const SizedBox(width: 6),
                          const Text('توثيق الحساب'),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
              ),
              Panel(
                glow: true,
                child: Column(
                  children: [
                    _title(
                        'المعلومات الشخصية',
                        GoldChip(
                            label: '✎ تعديل الكل',
                            onTap: () => edit(context))),
                    info(Icons.person_outline, 'الاسم الكامل',
                        user?.name ?? 'لم تسجّل الدخول'),
                    info(Icons.phone_outlined, 'رقم الهاتف',
                        user?.phone ?? '—'),
                    info(
                        Icons.mail_outline,
                        'البريد الإلكتروني',
                        repo.email ?? '—',
                        (account?.emailVerified ?? false)
                            ? _badge('مؤكد ✓')
                            : null),
                    info(Icons.location_on_outlined, 'الموقع',
                        repo.position == null ? 'الموقع غير مفعّل' : 'محدد عبر GPS'),
                    info(
                        Icons.calendar_month,
                        'تاريخ الانضمام',
                        joined == null || user == null
                            ? '—'
                            : formatDate(joined)),
                  ],
                ),
              ),
              Panel(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.lock_outline, color: gold),
                      title: const Text('تغيير كلمة المرور'),
                      subtitle: const Text('رابط التغيير بيوصلك على إيميلك',
                          style: TextStyle(color: muted, fontSize: 11)),
                      trailing:
                          const Icon(Icons.chevron_right, color: muted),
                      onTap: () async {
                        final email = repo.email;
                        if (email == null) {
                          openScreen(context, LoginScreen(repo: repo));
                          return;
                        }
                        final messenger = ScaffoldMessenger.of(context);
                        final text = await repo.resetPassword(email);
                        messenger
                            .showSnackBar(SnackBar(content: Text(text)));
                      },
                    ),
                    if (user != null) ...[
                      const Divider(color: line, height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading:
                            const Icon(Icons.delete_forever, color: _red),
                        title: const Text('حذف الحساب',
                            style: TextStyle(color: _red)),
                        onTap: () => remove(context),
                      ),
                    ],
                    const Divider(color: line, height: 1),
                    ValueListenableBuilder<bool>(
                      valueListenable: sounds,
                      builder: (_, on, __) => SwitchLine(
                          title: 'صوت التنبيهات',
                          value: on,
                          onChanged: (v) => setSwitch(sounds, 'sounds', v)),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: haptics,
                      builder: (_, on, __) => SwitchLine(
                          title: 'الاهتزازات التفاعلية',
                          value: on,
                          onChanged: (v) => setSwitch(haptics, 'haptics', v)),
                    ),
                  ],
                ),
              ),
              if (user != null)
                LoyaltyCard(repo.myRequests
                    .whereType<Order>()
                    .where((o) => o.status == BookingStatus.delivered)
                    .length),
              const SizedBox(height: 12),
              GoldWide(
                  label: 'حفظ التغييرات',
                  onTap: () => Navigator.of(context).pop()),
              Center(
                child: SelectableText('معرّف هذا الجهاز: ${repo.uid ?? '—'}',
                    style: const TextStyle(color: muted, fontSize: 11)),
              ),
            ],
          );
        },
      );
}

/// الموقع والمنطقة.
class LocationPage extends StatefulWidget {
  final Repository repo;
  const LocationPage({super.key, required this.repo});

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  Future<void> update() async {
    final messenger = ScaffoldMessenger.of(context);
    final place = await Navigator.of(context).push<PickedPlace>(
        MaterialPageRoute(builder: (_) => const MapPickPage()));
    if (place == null) return;
    await setSwitch(useLocation, 'useLocation', true);
    await widget.repo.savePlace(place.lat, place.lng, place.name);
    messenger.showSnackBar(SnackBar(
        content: Text(place.name.isEmpty
            ? 'انحفظ الموقع، بس ما قدرنا نجيب اسم المكان'
            : 'أنت في: ${place.name}')));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) {
          final repo = widget.repo;
          return PageShell(
            title: 'موقعي',
            subtitle: 'الأماكن القريبة منك حسب GPS',
            actions: [SquareButton(icon: Icons.my_location, onTap: update)],
            children: [
              Panel(
                glow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('◉ موقعك الحالي المحدد',
                              style: TextStyle(
                                  color: gold, fontWeight: FontWeight.w700)),
                        ),
                        GoldButton(
                            label: 'تحديث الموقع',
                            icon: Icons.refresh,
                            onTap: update),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                        repo.picked != null
                            ? (repo.pickedName.isEmpty
                                ? 'تم تحديد موقعك'
                                : repo.pickedName)
                            : repo.position == null
                                ? 'الموقع غير مفعّل'
                                : 'تم تحديد موقعك',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    if (repo.position != null) _badge('GPS شغّال'),
                    const Text('يتم عرض الأماكن الأقرب إليك أولاً',
                        style: TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تفضيلات الموقع',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    ValueListenableBuilder<bool>(
                      valueListenable: useLocation,
                      builder: (_, on, __) => SwitchLine(
                        title: 'تحديد تلقائي عبر الـ GPS',
                        value: on,
                        onChanged: (v) async {
                          await setSwitch(useLocation, 'useLocation', v);
                          await repo.locate();
                        },
                      ),
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: searchRadius,
                      builder: (_, km, __) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '«قريب مني» ضمن دائرة نصف قطرها (${km.round()} كم)',
                              style: const TextStyle(fontSize: 13)),
                          Slider(
                              min: 1,
                              max: 30,
                              value: km,
                              activeColor: gold,
                              onChanged: setRadius),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              GoldWide(
                  label: 'تأكيد الموقع والمنطقة',
                  onTap: () => Navigator.of(context).pop()),
            ],
          );
        },
      );
}

/// معاينة رؤية الزبون للمدير.
class CustomerView extends StatefulWidget {
  final Repository repo;
  const CustomerView({super.key, required this.repo});

  @override
  State<CustomerView> createState() => _CustomerViewState();
}

class _CustomerViewState extends State<CustomerView> {
  String? type;
  bool outdoor = false;

  void book(Venue venue, [String? extra]) {
    if (extra != null && !widget.repo.giftsOn(venue)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('المكان لسا ما فعّل إضافات الهدايا')));
      return;
    }
    if (widget.repo.user == null) {
      openScreen(context, LoginScreen(repo: widget.repo));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bg2,
      builder: (_) =>
          BookingSheet(repo: widget.repo, venue: venue, extra: extra),
    );
  }

  Widget gift(IconData icon, String name, Venue venue) => Expanded(
        child: Panel(
          child: Row(
            children: [
              Icon(icon, color: gold, size: 36),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                    const Text('السعر من المكان',
                        style: TextStyle(color: gold, fontSize: 11)),
                    const SizedBox(height: 4),
                    GoldChip(
                        label: '+ أضف للحجز',
                        onTap: () => book(venue, name)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) {
          final repo = widget.repo;
          final venues = repo.venues
              .where((v) => v.active)
              .where((v) => type == null || v.type == type)
              .where(
                  (v) => !outdoor || v.tables.any((t) => t.place == 'خارجي'))
              .toList();
          final offers = [
            for (final v in venues)
              for (final o in repo.offersOf(v)) (v, o),
          ];
          return PageShell(
            tab: 0,
            title: 'معاينة رؤية الزبون',
            actions: [
              NameChip(role: 'المستخدم', name: repo.user?.name ?? '—')
            ],
            subtitle: 'كيف يرى المستخدم التطبيق • وضع العميل',
            children: [
              Panel(
                glow: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _badge('👁 وضع رؤية الزبون نشط'),
                          const SizedBox(height: 4),
                          const Text(
                              'أنت تتصفح التطبيق الآن كزبون عادي لتجربة رحلة الحجز والهدايا بالكامل.',
                              style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GoldButton(
                        label: 'العودة للإدارة',
                        onTap: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
              CategoryPills(
                selected: type,
                onSelected: (t) => setState(() => type = t),
                extra: [
                  ('جلسات خارجية', Icons.deck, outdoor,
                      () => setState(() => outdoor = !outdoor)),
                ],
              ),
              const SizedBox(height: 12),
              for (final v in venues.take(1))
                Panel(
                  glow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 180, child: Picture(v.name, big: true)),
                      const SizedBox(height: 8),
                      Text('${v.name} • الحراك',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                      Text(v.area,
                          style:
                              const TextStyle(color: muted, fontSize: 12)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                              child: Text(repo.rating(v),
                                  style: const TextStyle(color: gold))),
                          LiveStatus(repo: repo, venue: v, mini: true),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GoldWide(
                          label: 'احجز طاولة الآن',
                          icon: Icons.arrow_forward,
                          onTap: () => book(v)),
                    ],
                  ),
                ),
              if (venues.isNotEmpty) ...[
                _title('أضف هدية ومفاجأة لطاولتك 🎁'),
                const Text('تُجهَّز على طاولتك قبل وصولك',
                    style: TextStyle(color: muted, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    gift(Icons.local_florist, 'باقة ورد', venues.first),
                    const SizedBox(width: 8),
                    gift(Icons.cake, 'قالب كيك', venues.first),
                  ],
                ),
              ],
              _title('عروض حصرية لك'),
              if (offers.isEmpty)
                const Panel(child: Text('لا توجد عروض حالياً')),
              for (final (v, o) in offers)
                Panel(
                  glow: true,
                  child: InkWell(
                    onTap: () => openVenue(context, repo, v),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${o.title} ✨',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${v.name} · ${o.details}',
                            style: const TextStyle(fontSize: 12)),
                        Text('${money(o.price)} بدل ${money(o.oldPrice)}',
                            style: const TextStyle(color: gold)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

bool _today(DateTime t) {
  final now = DateTime.now();
  return t.year == now.year && t.month == now.month && t.day == now.day;
}

/// لوحة مدير المنشأة.
class ManagerPanel extends StatefulWidget {
  final Repository repo;
  const ManagerPanel({super.key, required this.repo});

  @override
  State<ManagerPanel> createState() => _ManagerPanelState();
}

class _ManagerPanelState extends State<ManagerPanel> {
  String? chosen;

  Future<void> save(Venue venue, String key, Object value) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await widget.repo.setStatusFlag(venue, key, value);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void all() => openRole(context, widget.repo, 'كل الحجوزات والطلبات',
      (_) => BookingsScreen(repo: widget.repo, forOwner: true));

  Widget action(IconData icon, String title, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 92,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.all(6),
            decoration: cardBox(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: gold),
                const SizedBox(height: 6),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) {
          final repo = widget.repo;
          final venues = repo.managedVenues;
          if (venues.isEmpty) {
            return const PageShell(
                title: 'لوحة مدير المنشأة',
                subtitle: 'بوكينج أدفايزور',
                children: [Panel(child: Text('ما في محل مربوط بحسابك'))]);
          }
          final venue = venues.firstWhere((v) => v.name == chosen,
              orElse: () => venues.first);
          final mine =
              repo.managedRequests.where((r) => r.venue == venue).toList();
          final booked = {
            for (final b in mine.whereType<Booking>())
              if (_today(b.time) &&
                  (b.status == BookingStatus.pending ||
                      b.status == BookingStatus.confirmed))
                b.table.number: b,
          };
          final waiting = mine
              .where((r) => r.status == BookingStatus.pending)
              .toList()
              .reversed
              .toList();
          final total = venue.tables.length;
          final percent =
              total == 0 ? 0 : (booked.length * 100 / total).round();
          final revenue = mine
              .whereType<Order>()
              .where((o) =>
                  o.status == BookingStatus.delivered &&
                  _today(DateTime.fromMillisecondsSinceEpoch(o.created)))
              .fold<int>(0, (s, o) => s + o.total);
          return PageShell(
            title: 'لوحة مدير المنشأة',
            subtitle: '${venue.name} • الحراك',
            actions: [
              NameChip(role: 'مدير المكان', name: repo.user?.name ?? '—')
            ],
            children: [
              if (venues.length > 1)
                DropdownButton<String>(
                  isExpanded: true,
                  dropdownColor: bg2,
                  value: venue.name,
                  items: [
                    for (final v in venues)
                      DropdownMenuItem(value: v.name, child: Text(v.name)),
                  ],
                  onChanged: (v) => setState(() => chosen = v),
                ),
              Panel(
                glow: true,
                child: Column(
                  children: [
                    _title(
                        'الحالة الفورية للمطعم',
                        const Text('● متصل ومباشر',
                            style: TextStyle(color: _green, fontSize: 12))),
                    SwitchLine(
                        title: 'استقبال الحجوزات الفورية',
                        value: repo.accepting(venue),
                        onChanged: (v) => save(venue, 'accepting', v)),
                    SwitchLine(
                        title: 'استقبال طلبات التوصيل',
                        value: repo.delivering(venue),
                        onChanged: (v) => save(venue, 'delivering', v)),
                    SwitchLine(
                        title: 'تفعيل إضافات الهدايا على الطاولات',
                        value: repo.giftsOn(venue),
                        onChanged: (v) => save(venue, 'gifts', v)),
                    Row(
                      children: [
                        const Expanded(
                            child: Text('مستوى الازدحام الحالي',
                                style: TextStyle(fontSize: 13))),
                        for (final c in const ['هادئ', 'متوسط', 'مزدحم'])
                          GestureDetector(
                            onTap: () => save(venue, 'crowd', c),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: repo.crowd(venue) == c
                                    ? brand
                                    : bg.withAlpha(120),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: repo.crowd(venue) == c
                                        ? gold
                                        : line),
                              ),
                              child: Text(c,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _title('إشغال الطاولات وحالة المقاعد',
                  _badge('$percent٪ (${booked.length} / $total طاولة)')),
              LayoutBuilder(
                builder: (_, c) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in venue.tables)
                      Container(
                        width: (c.maxWidth - 16) / 3,
                        padding: const EdgeInsets.all(8),
                        decoration: cardBox().copyWith(
                            border: Border.all(
                                color: booked.containsKey(t.number)
                                    ? gold
                                    : line)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Icon(Icons.circle,
                                  size: 10,
                                  color: booked.containsKey(t.number)
                                      ? _green
                                      : gold),
                            ),
                            Text(
                                'طاولة ${t.number} • ${t.place} • ${t.seats}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11)),
                            const SizedBox(height: 4),
                            _badge(booked.containsKey(t.number)
                                ? 'محجوزة (${clockOf(booked[t.number]!.time)})'
                                : 'متاحة'),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _title('إجراءات الإدارة'),
              OutlinedButton.icon(
                onPressed: () => openRole(context, repo, 'الدليفريات',
                    (_) => DriversPage(repo: repo, manage: repo.isAdmin)),
                icon: const Icon(Icons.two_wheeler, color: gold),
                label: const Text('الدليفريات المتاحين'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => openRole(context, repo, 'Delivery Zones',
                    (_) => DeliveryZonesPage(repo: repo, venue: venue)),
                icon: const Icon(Icons.map, color: gold),
                label: const Text('مناطق التوصيل (Delivery Zones)'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => openRole(context, repo, 'متوفر / خلص',
                    (_) => AvailabilityScreen(repo: repo)),
                icon: const Icon(Icons.no_food),
                label: const Text('خلص صنف؟ اطفيه من المنيو'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  action(
                      Icons.edit_note,
                      'تعديل المنيو والأسعار',
                      () => openRole(context, repo, 'تعديل المينيو',
                          (_) => MenuEditor(repo: repo))),
                  action(
                      Icons.event_available,
                      'إضافة حجز يدوي',
                      () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: bg2,
                            builder: (_) =>
                                BookingSheet(repo: repo, venue: venue),
                          )),
                  action(Icons.list, 'قائمة الانتظار (${waiting.length})', all),
                  action(
                      Icons.insights,
                      'تقارير اليوم',
                      () => showDialog<void>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('تقرير اليوم'),
                              content: Text(
                                  'حجوزات نشطة: ${booked.length}\nبالانتظار: ${waiting.length}\nمبيعات التوصيل: ${money(revenue)}'),
                            ),
                          )),
                ],
              ),
              const SizedBox(height: 16),
              _title('طلبات الحجز الواردة', _badge('${waiting.length}')),
              if (waiting.isEmpty)
                const Panel(child: Text('ما في طلبات بالانتظار')),
              for (final r in waiting)
                Panel(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                r is Booking
                                    ? '🪑 طاولة ${r.table.number} • ${r.table.place}'
                                    : '🛵 طلب توصيل ${r.number}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                r is Booking
                                    ? '${r.name} • ${r.guests} أشخاص'
                                    : r.name,
                                style: const TextStyle(
                                    color: muted, fontSize: 12)),
                            if (r is Booking)
                              Text('${formatDate(r.time)} ${clockOf(r.time)}',
                                  style: const TextStyle(
                                      color: muted, fontSize: 11)),
                            if (r is Booking && r.occasion.contains(' + '))
                              _badge('مع هدية 🎁'),
                          ],
                        ),
                      ),
                      GoldButton(
                          label: 'قبول',
                          icon: Icons.check,
                          onTap: () => acceptRequest(context, repo, r)),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            foregroundColor: _red,
                            side: const BorderSide(color: _red)),
                        onPressed: () => rejectRequest(context, repo, r),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('رفض'),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

/// لوحة السائق والتوصيل.
class DriverPanel extends StatelessWidget {
  final Repository repo;
  const DriverPanel({super.key, required this.repo});

  Widget stat(IconData icon, String title, String value, String hint) =>
      Expanded(
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: gold, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12))),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                child: Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              Text(hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 11)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          // المدير يرى كل الطلبات المرسلة لأي سائق
          final all = repo.requests
              .whereType<Order>()
              .where((o) =>
                  repo.isDriver && o.driver == repo.uid ||
                  repo.isAdmin && o.driver.isNotEmpty)
              .toList();
          final open = all
              .where((o) =>
                  o.status == BookingStatus.pending ||
                  o.status == BookingStatus.confirmed ||
                  o.status == BookingStatus.onTheWay)
              .toList()
              .reversed
              .toList();
          final today = all
              .where((o) =>
                  _today(DateTime.fromMillisecondsSinceEpoch(o.created)))
              .toList();
          final done = today
              .where((o) => o.status == BookingStatus.delivered)
              .toList();
          final cash = done
              .where((o) => o.paymentRef.isEmpty)
              .fold<int>(0, (s, o) => s + o.total);
          final rated = all.where((o) => o.stars > 0).toList();
          final rating = rated.isEmpty
              ? '—'
              : '★ ${(rated.fold<int>(0, (s, o) => s + o.stars) / rated.length).toStringAsFixed(1)}';
          return PageShell(
            title: 'لوحة السائق والتوصيل',
            subtitle: 'بوكينج أدفايزور • درعا، الحراك',
            actions: [
              NameChip(role: 'الكابتن', name: repo.user?.name ?? '—')
            ],
            children: [
              if (repo.isDriver)
                Panel(
                  glow: true,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.circle,
                        color: repo.driverAvailable ? _green : danger,
                        size: 16),
                    title: Text(repo.driverAvailable
                        ? 'متاح للطلبات'
                        : 'غير متاح'),
                    value: repo.driverAvailable,
                    onChanged: (v) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final error = await repo.setDriverState(available: v);
                      if (error != null) {
                        messenger.showSnackBar(
                            SnackBar(content: Text(error)));
                      }
                    },
                  ),
                ),
              Row(
                children: [
                  stat(Icons.delivery_dining, 'طلبات اليوم',
                      '${today.length} رحلات', '${open.length} قيد التوصيل'),
                  const SizedBox(width: 8),
                  stat(Icons.check_circle, 'المكتملة', '${done.length}',
                      'من طلبات اليوم'),
                ],
              ),
              Row(
                children: [
                  stat(Icons.account_balance_wallet, 'نقدي محصّل',
                      money(cash), 'من طلبات اليوم'),
                  const SizedBox(width: 8),
                  stat(Icons.star, 'تقييم الكابتن', rating,
                      '${rated.length} تقييم'),
                ],
              ),
              _title('الطلبات النشطة للتوصيل',
                  Text('(${open.length})', style: const TextStyle(color: gold))),
              if (open.isEmpty)
                const Panel(child: Text('ما في طلبات هلق')),
              for (final (i, o) in open.indexed)
                Panel(
                  glow: i == 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _title('طلب توصيل #${o.number}',
                          _badge(o.statusText)),
                      Text('🏪 من: ${o.venue.name} - ${o.venue.area}',
                          style: const TextStyle(fontSize: 12)),
                      Text('📍 إلى: ${o.area} - ${o.address}',
                          style: const TextStyle(fontSize: 12)),
                      if (o.recipient case final to?) ...[
                        Text('👤 المستلم: ${to.name} - ${to.phone}',
                            style: const TextStyle(fontSize: 12)),
                        if (to.courierNote.isNotEmpty)
                          Text('📝 ${to.courierNote}',
                              style: const TextStyle(fontSize: 12)),
                        if (to.giftMessage.isNotEmpty)
                          Text('🎁 ${to.giftMessage}',
                              style: const TextStyle(fontSize: 12)),
                        if (to.hideSender)
                          const Text('لا تذكر اسم المرسل للمستلم',
                              style: TextStyle(color: gold, fontSize: 12)),
                      ],
                      if (o.hasVoice) VoiceButton(requestId: o.id),
                      if (repo.roadKm(o) != null)
                        Text(
                            '📏 حوالي ${repo.roadKm(o)!.toStringAsFixed(1)} كم',
                            style: const TextStyle(fontSize: 12)),
                      if (o.priced)
                        Text(
                            'أجرة التوصيل: ${o.fee == 0 ? 'مجاني' : money(o.fee)} · مستحقك: ${money(o.courierDue)}',
                            style: const TextStyle(color: gold, fontSize: 12)),
                      Text(
                          'المحتويات: ${o.lines.map((l) => '${l.quantity} × ${l.name}').join(' + ')}',
                          style: const TextStyle(fontSize: 12)),
                      Text(
                          '${o.paymentRef.isEmpty ? 'حصّل ${money(o.total)}' : o.fee > 0 ? 'الطلب مدفوع شام كاش، حصّل أجرة التوصيل ${money(o.fee)}' : 'مدفوع شام كاش'}',
                          style:
                              const TextStyle(color: muted, fontSize: 12)),
                      Wrap(
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                callPhone(context, o.contactPhone),
                            icon: const Icon(Icons.call, color: gold),
                            label: Text(o.contactName),
                          ),
                          if (o.location.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => openLink(context, o.location),
                              icon: const Icon(Icons.map, color: gold),
                              label: const Text('فتح موقع التوصيل على الخريطة'),
                            ),
                        ],
                      ),
                      if (!o.ready)
                        const Text('بانتظار المطعم يحدد أجرة التوصيل',
                            style: TextStyle(color: muted, fontSize: 12))
                      else if (o.status == BookingStatus.pending)
                        const Text('بانتظار تأكيد المطعم',
                            style: TextStyle(color: muted, fontSize: 12))
                      else if (o.status == BookingStatus.confirmed &&
                          o.stage.isEmpty)
                        GoldWide(
                            label: 'تم استلام الطلب من المطعم',
                            icon: Icons.shopping_bag,
                            onTap: () =>
                                repo.driverStep(o, stage: 'picked'))
                      else if (o.status == BookingStatus.confirmed)
                        GoldWide(
                            label: 'أنا رايح أوصّل',
                            icon: Icons.delivery_dining,
                            onTap: () => repo.driverStep(o,
                                status: BookingStatus.onTheWay))
                      else if (o.stage != 'arrived')
                        GoldWide(
                            label: 'وصلت لمكان الطلب',
                            icon: Icons.place,
                            onTap: () =>
                                repo.driverStep(o, stage: 'arrived'))
                      else ...[
                        GoldWide(
                            label: o.recipient?.forOther == true
                                ? 'اتصل بالمستلم'
                                : 'اتصل بصاحب الطلب',
                            icon: Icons.call,
                            onTap: () =>
                                callPhone(context, o.contactPhone)),
                        GoldWide(
                            label: 'تم التسليم',
                            icon: Icons.done_all,
                            onTap: () => repo.driverStep(o,
                                status: BookingStatus.delivered)),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
