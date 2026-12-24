import 'package:flutter/material.dart';

import '../appearance.dart';
import '../empty_state.dart';
import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';

/// رقم الدعم الفني (واتساب). فارغ حتى يحدده صاحب التطبيق.
const supportPhone = '';

Widget _page(String title, Widget body) => Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: bg),
      body: body,
    );

void openPage(BuildContext context, String title, Widget body) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => _page(title, body)));

class ProfilePage extends StatefulWidget {
  final Repository repo;
  const ProfilePage({super.key, required this.repo});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const kinds = ['حجز طاولة', 'طلب توصيل', 'مشكلة تقنية', 'غير ذلك'];
  final text = TextEditingController();
  String kind = kinds.first;
  bool busy = false;
  String? result;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final user = widget.repo.user;
    if (user == null) {
      setState(() => result = 'سجّل الدخول أولاً، أو ابعت من «شكاوى وملاحظات»');
      return;
    }
    if (text.text.trim().isEmpty) {
      setState(() => result = 'اكتب تفاصيل المشكلة');
      return;
    }
    setState(() => busy = true);
    final error = await widget.repo.sendMessage(
        'complaint', user.name, user.phone, '[$kind] ${text.text.trim()}');
    if (!mounted) return;
    setState(() {
      busy = false;
      result = error ?? 'وصلتنا، شكراً';
      if (error == null) text.clear();
    });
  }

  Widget title(IconData icon, String label) => Row(
        children: [
          Icon(icon, color: gold),
          const SizedBox(width: 8),
          Text(label,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final user = repo.user;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardBox(),
          child: Row(
            children: [
              const Avatar(size: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? 'ضيف',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    if (repo.isAdmin)
                      const Text('مدير التطبيق',
                          style: TextStyle(color: gold)),
                    Text(user?.phone ?? 'لم تسجّل الدخول',
                        style: const TextStyle(color: muted)),
                    if (repo.email != null)
                      Text(repo.email!,
                          style: const TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (user != null)
          LoyaltyCard(repo.myRequests
              .whereType<Order>()
              .where((o) => o.status == BookingStatus.delivered)
              .length),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: cardBox(),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                title(Icons.shield_outlined, 'الخصوصية والأمان'),
                ValueListenableBuilder<bool>(
                  valueListenable: useLocation,
                  builder: (_, on, __) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('استعمال موقعي لترتيب الأقرب'),
                    value: on,
                    onChanged: (v) async {
                      await setSwitch(useLocation, 'useLocation', v);
                      await repo.locate();
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إدارة البيانات وسياسة الخصوصية'),
                  trailing: const Icon(Icons.chevron_right, color: muted),
                  onTap: () => openPage(
                      context, 'سياسة الخصوصية', const PrivacyPage()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: cardBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title(Icons.support_agent, 'الشكاوى والدعم الفني'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: kind,
                dropdownColor: bg2,
                decoration: const InputDecoration(labelText: 'نوع المشكلة'),
                items: [
                  for (final k in kinds)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => kind = v ?? kind,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: text,
                maxLines: 4,
                decoration: const InputDecoration(
                    hintText: 'اكتب تفاصيل المشكلة أو الشكوى هنا...'),
              ),
              if (result != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(result!, textAlign: TextAlign.center),
                ),
              const SizedBox(height: 10),
              GoldButtonWide(
                  label: busy ? 'لحظة...' : 'إرسال',
                  onTap: busy ? null : send),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.badge),
          title: const Text('معرّف هذا الجهاز'),
          subtitle: SelectableText(repo.uid ?? 'غير متصل'),
        ),
      ],
    );
  }
}

class GoldButtonWide extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const GoldButtonWide({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => FilledButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.check),
      label: Text(label));
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const questions = [
    ['كيف بحجز طاولة؟', 'افتح المكان، اكبس «احجز طاولة»، واختار اليوم والساعة والطاولة.'],
    ['كيف بطلب توصيل؟', 'من المينيو اكبس + جنب الصنف، وبعدين «اطلب توصيل».'],
    ['كيف بعرف إذا تأكد حجزي؟', 'من صفحة الحجوزات، أو من الجرس فوق.'],
    ['كيف بلغي الحجز؟', 'من صفحة الحجوزات، طالما لسا «بانتظار التأكيد».'],
  ];

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final q in questions)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: cardBox(),
              child: ExpansionTile(
                shape: const Border(),
                title: Text(q[0]),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [Text(q[1])],
              ),
            ),
          if (supportPhone.isNotEmpty)
            FilledButton.icon(
              onPressed: () => openWhatsApp(
                  context, 'مرحبا، بدي مساعدة', supportPhone),
              icon: const Icon(Icons.chat),
              label: const Text('راسلنا على واتساب'),
            )
          else
            const Text('إذا ما لقيت جوابك، ابعتلنا من «شكاواي».',
                textAlign: TextAlign.center, style: TextStyle(color: muted)),
        ],
      );
}

class SoonPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const SoonPage(
      {super.key,
      required this.icon,
      required this.title,
      required this.text});

  @override
  Widget build(BuildContext context) => Center(
      child: EmptyState(icon: icon, title: title, text: text));
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const parts = [
    ['شو منحفظ', 'اسمك ورقمك وإيميلك، وحجوزاتك وطلباتك وتقييماتك ورسائلك.'],
    ['الموقع', 'بيُستعمل على تلفونك لترتيب الأماكن الأقرب. ما بينبعت إلا إذا كبست «أضف موقعي» بطلب توصيل.'],
    ['مين بيشوف طلبك', 'المكان يلي طلبت منه، وإدارة التطبيق.'],
    ['وين محفوظ', 'بقاعدة بيانات Firebase التابعة لشركة Google.'],
    ['الحذف', 'ابعت طلب من «شكاواي» لحذف حسابك وبياناتك.'],
  ];

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final p in parts) ...[
            Text(p[0],
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 17, color: gold)),
            const SizedBox(height: 6),
            Text(p[1]),
            const SizedBox(height: 18),
          ],
        ],
      );
}

/// إرسال شكوى، أو طلب انضمام مطعم.
class MessagePage extends StatefulWidget {
  final Repository repo;
  final String kind; // complaint أو join (مطعم) أو driver
  const MessagePage(
      {super.key, required this.repo, this.kind = 'complaint'});

  @override
  State<MessagePage> createState() => _MessagePageState();
}

class _MessagePageState extends State<MessagePage> {
  late final name = TextEditingController(text: widget.repo.user?.name);
  late final phone = TextEditingController(text: widget.repo.user?.phone);
  final text = TextEditingController();
  bool busy = false;
  String? result;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (name.text.trim().isEmpty ||
        phone.text.trim().length < 9 ||
        text.text.trim().isEmpty) {
      setState(() => result = 'عبّي كل الخانات ورقم صحيح');
      return;
    }
    setState(() => busy = true);
    final error = await widget.repo.sendMessage(
        widget.kind, name.text.trim(), phone.text.trim(), text.text.trim());
    if (!mounted) return;
    setState(() {
      busy = false;
      result = error ?? 'وصلتنا، شكراً';
      if (error == null) text.clear();
    });
  }

  Widget field(TextEditingController c, String label,
          {TextInputType? keyboard, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          field(name, 'الاسم'),
          field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
          field(
              text,
              widget.kind == 'join'
                  ? 'اسم المحل ومكانه ونوعه'
                  : widget.kind == 'driver'
                      ? 'وين ساكن وشو عندك (موتور، سيارة)'
                      : 'اكتب شكواك',
              lines: 4),
          if (result != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(result!, textAlign: TextAlign.center),
            ),
          FilledButton.icon(
            onPressed: busy ? null : send,
            icon: const Icon(Icons.send),
            label: Text(busy ? 'لحظة...' : 'إرسال'),
          ),
        ],
      );
}

/// للمدير: الشكاوى وطلبات الانضمام.
class InboxPage extends StatelessWidget {
  final Repository repo;
  const InboxPage({super.key, required this.repo});

  void report(BuildContext context, String? error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? 'تمت الموافقة')));
  }

  Future<void> approveOwner(BuildContext context, String uid) async {
    final venue = await showDialog<Venue>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('أي محل إلو؟ (ضيفه أولاً من المطاعم المشتركة)'),
        children: [
          for (final v in repo.venues)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialog).pop(v),
              child: Text(v.name),
            ),
        ],
      ),
    );
    if (venue == null) return;
    final error = await repo.setOwner(uid, venue);
    if (context.mounted) report(context, error);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: repo.messages(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تأكد إنك نشرت القواعد الجديدة'));
          }
          final list = snapshot.data;
          if (list == null) return const CoffeeLoader();
          if (list.isEmpty) {
            return const Center(child: Text('لا توجد رسائل'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final m in list)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: cardBox(),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                            m['kind'] == 'join'
                                ? Icons.store
                                : m['kind'] == 'driver'
                                    ? Icons.two_wheeler
                                    : Icons.support_agent,
                            color: gold),
                        title: Text('${m['name']} - ${m['phone']}'),
                        subtitle: Text('${m['text']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.call, color: gold),
                          onPressed: () =>
                              callPhone(context, '${m['phone']}'),
                        ),
                      ),
                      if (m['kind'] == 'driver')
                        TextButton.icon(
                          onPressed: () async => report(
                              context,
                              await repo.addDriver('${m['uid']}',
                                  '${m['name']}', '${m['phone']}')),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('وافق كسائق'),
                        ),
                      if (m['kind'] == 'join')
                        TextButton.icon(
                          onPressed: () => approveOwner(context, '${m['uid']}'),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('وافق واربطه بمحل'),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
