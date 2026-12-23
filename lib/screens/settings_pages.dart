import 'package:flutter/material.dart';

import '../empty_state.dart';
import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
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

class ProfilePage extends StatelessWidget {
  final Repository repo;
  const ProfilePage({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    final user = repo.user;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Center(
          child: CircleAvatar(
            radius: 46,
            backgroundColor: brand,
            child: Icon(Icons.person, size: 50, color: gold),
          ),
        ),
        const SizedBox(height: 12),
        Text(user?.name ?? 'ضيف',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
        Text(user?.phone ?? 'لم تسجّل الدخول',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted)),
        const SizedBox(height: 20),
        if (user != null)
          LoyaltyCard(repo.myRequests
              .whereType<Order>()
              .where((o) => o.status == BookingStatus.delivered)
              .length),
        ListTile(
          leading: const Icon(Icons.badge),
          title: const Text('معرّف هذا الجهاز'),
          subtitle: SelectableText(repo.uid ?? 'غير متصل'),
        ),
      ],
    );
  }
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
