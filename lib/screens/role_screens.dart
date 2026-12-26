import 'add_page.dart';
import 'delivery_screens.dart';
import 'package:flutter/material.dart';

import '../empty_state.dart';
import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../verification.dart';
import '../widgets.dart';
import '../winter.dart';
import 'settings_pages.dart';
import 'stats_screen.dart';
import 'subscribers_screen.dart';

/// صفحة دور (مدير، مطعم، دليفري) فوق الخلفية الشتوية.
void openRole(BuildContext context, Repository repo, String title,
    Widget Function(BuildContext) body) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: bg),
      body: WinterScene(
        child: ListenableBuilder(
            listenable: repo, builder: (context, _) => body(context)),
      ),
    ),
  ));
}

/// عدّادات تتحرك حتى القيمة.
class Counters extends StatelessWidget {
  final List<(IconData, String, int)> items;
  const Counters(this.items, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            for (final (i, item) in items.indexed)
              Expanded(
                child: FadeSlideIn(
                  index: i,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: cardBox(),
                    child: Column(
                      children: [
                        Icon(item.$1, color: gold),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: item.$3.toDouble()),
                          duration: const Duration(milliseconds: 900),
                          builder: (_, v, __) => FittedBox(
                            child: Text('${v.round()}',
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                        Text(item.$2,
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(color: muted, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

int _count(Iterable<Request> list, BookingStatus status) =>
    list.where((r) => r.status == status).length;

/// شاشة مدير التطبيق.
class AdminScreen extends StatelessWidget {
  final Repository repo;
  const AdminScreen({super.key, required this.repo});

  Widget tool(IconData icon, String title, VoidCallback onTap) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right, color: muted),
          onTap: onTap,
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          Counters([
            (Icons.storefront, 'أماكن', repo.venues.length),
            (Icons.event_seat, 'حجوزات', repo.requests.whereType<Booking>().length),
            (Icons.delivery_dining, 'طلبات', repo.requests.whereType<Order>().length),
            (
              Icons.hourglass_top,
              'بالانتظار',
              _count(repo.requests, BookingStatus.pending)
            ),
          ]),
          tool(Icons.inbox, 'طلبات الانضمام والشكاوى', () {
            openRole(context, repo, 'الرسائل', (_) => InboxPage(repo: repo));
          }),
          tool(Icons.verified_user, 'طلبات التوثيق', () {
            openRole(context, repo, 'طلبات التوثيق',
                (_) => const VerificationAdminPage());
          }),
          tool(Icons.add_circle, 'إضافة محل أو سائق', () {
            openRole(context, repo, 'إضافة', (_) => AddHubPage(repo: repo));
          }),
          tool(Icons.group, 'المطاعم المشتركة', () {
            openRole(context, repo, 'المطاعم',
                (_) => SubscribersScreen(repo: repo));
          }),
          tool(Icons.two_wheeler, 'سائقو الدليفري', () {
            openRole(context, repo, 'السائقون', (_) => DriversPage(repo: repo));
          }),
          tool(Icons.price_change, 'Delivery Pricing Settings', () {
            openRole(context, repo, 'Delivery Pricing Settings',
                (_) => DeliveryPricingPage(repo: repo));
          }),
          tool(Icons.bar_chart, 'إحصائيات', () {
            openRole(
                context, repo, 'إحصائيات', (_) => StatsScreen(repo: repo));
          }),
        ],
      );
}

class DriversPage extends StatelessWidget {
  final Repository repo;
  final bool manage;
  const DriversPage({super.key, required this.repo, this.manage = true});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: repo.drivers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تأكد إنك نشرت القواعد الجديدة'));
          }
          final list = snapshot.data;
          if (list == null) return const CoffeeLoader();
          if (list.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.two_wheeler,
                title: 'ما في سائقين لسا',
                text: 'السائق بيقدّم من «اشتغل معنا دليفري»، وإنت بتوافق من الرسائل',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final d in list)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: cardBox(),
                  child: ListTile(
                    leading: Icon(Icons.circle,
                        color: driverFree(d) ? Colors.green : danger),
                    title: Row(children: [
                      Flexible(child: Text('${d['name']}')),
                      VerifyBadge(repo.badgeOf('${d['id']}')),
                    ]),
                    subtitle: Text('${d['phone']} · ${driverLabel(d)}'),
                    trailing: !manage ? null : IconButton(
                      tooltip: 'إزالة',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => repo.removeDriver('${d['id']}'),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

bool driverFree(Map<String, dynamic> d) =>
    d['available'] == true && d['busy'] != true;

String driverLabel(Map<String, dynamic> d) => d['busy'] == true
    ? 'عم يوصّل'
    : d['available'] == true
        ? 'متاح'
        : 'غير متاح';

/// يختار المدير أو صاحب المحل سائقاً للطلب.
Future<void> pickDriver(
    BuildContext context, Repository repo, Order order) async {
  final messenger = ScaffoldMessenger.of(context);
  List<Map<String, dynamic>> list;
  try {
    list = await repo.drivers().first.timeout(const Duration(seconds: 10));
  } catch (_) {
    list = const [];
  }
  if (!context.mounted) return;
  if (list.isEmpty) {
    messenger.showSnackBar(
        const SnackBar(content: Text('ما في سائقين مسجّلين لسا')));
    return;
  }
  final chosen = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: const Text('لمين منرسل الطلب؟'),
      children: [
        for (final d in [
          ...list.where(driverFree),
          ...list.where((d) => !driverFree(d))
        ])
          SimpleDialogOption(
            onPressed:
                driverFree(d) ? () => Navigator.of(dialog).pop(d) : null,
            child: Row(
              children: [
                Icon(Icons.circle,
                    size: 14, color: driverFree(d) ? Colors.green : danger),
                const SizedBox(width: 8),
                Flexible(child: Text('${d['name']} - ${driverLabel(d)}')),
                VerifyBadge(repo.badgeOf('${d['id']}')),
              ],
            ),
          ),
      ],
    ),
  );
  if (chosen == null) return;
  final error = await repo.assignDriver(
      order, '${chosen['id']}', '${chosen['name']}');
  messenger.showSnackBar(SnackBar(content: Text(error ?? 'انبعت للسائق')));
}
