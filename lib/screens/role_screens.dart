import 'package:flutter/material.dart';

import '../empty_state.dart';
import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../widgets.dart';
import '../winter.dart';
import 'bookings_screen.dart';
import 'menu_editor.dart';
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

/// شاشة مدير المطعم: عدّادات ثم الحجوزات والطلبات.
class ManagerScreen extends StatelessWidget {
  final Repository repo;
  const ManagerScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    final all = repo.managedRequests;
    return Column(
      children: [
        Counters([
          (Icons.notifications_active, 'جديدة', _count(all, BookingStatus.pending)),
          (Icons.soup_kitchen, 'مؤكدة', _count(all, BookingStatus.confirmed)),
          (Icons.two_wheeler, 'بالطريق', _count(all, BookingStatus.onTheWay)),
          (Icons.done_all, 'وصلت', _count(all, BookingStatus.delivered)),
        ]),
        if (repo.managedVenues.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () => openRole(context, repo, 'تعديل المينيو',
                  (_) => MenuEditor(repo: repo)),
              icon: const Icon(Icons.menu_book, color: gold),
              label: const Text('المينيو والأسعار والدوام'),
            ),
          ),
        Expanded(child: BookingsScreen(repo: repo, forOwner: true)),
      ],
    );
  }
}

/// موتور يقطع أعلى شاشة الدليفري.
class _RidingBanner extends StatefulWidget {
  const _RidingBanner();

  @override
  State<_RidingBanner> createState() => _RidingBannerState();
}

class _RidingBannerState extends State<_RidingBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, child) => Align(
            alignment: Alignment(1.2 - 2.4 * controller.value, 0),
            child: child,
          ),
          child: Transform.flip(
            flipX: true,
            child: const Icon(Icons.delivery_dining, size: 40, color: gold),
          ),
        ),
      );
}

/// شاشة الدليفري: الطلبات المرسلة إليه.
class DriverScreen extends StatelessWidget {
  final Repository repo;
  const DriverScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    // المدير يرى كل الطلبات المرسلة لأي سائق
    final all = repo.requests
        .whereType<Order>()
        .where((o) => repo.isDriver && o.driver == repo.uid ||
            repo.isAdmin && o.driver.isNotEmpty)
        .toList()
        .reversed
        .toList();
    final open = all
        .where((o) =>
            o.status == BookingStatus.confirmed ||
            o.status == BookingStatus.onTheWay ||
            o.status == BookingStatus.pending)
        .toList();
    final done =
        all.where((o) => o.status == BookingStatus.delivered).toList();
    final cash = done
        .where((o) => o.paymentRef.isEmpty)
        .fold<int>(0, (sum, o) => sum + o.total);
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        const _RidingBanner(),
        Counters([
          (Icons.local_shipping, 'للتوصيل', open.length),
          (Icons.done_all, 'وصلت', done.length),
          (Icons.payments, 'نقدي محصّل', cash),
        ]),
        if (open.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 50),
            child: EmptyState(
              icon: Icons.two_wheeler,
              title: 'ما في طلبات هلق',
              text: 'لما يوصلك طلب بيرن الجرس وبيظهر هون',
            ),
          ),
        for (final (i, o) in open.indexed)
          FadeSlideIn(index: i, child: card(context, o)),
      ],
    );
  }

  Widget card(BuildContext context, Order o) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(14),
        decoration: cardBox(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('طلب ${o.number} من ${o.venue.name}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            DetailRows([
              ['الزبون', o.name],
              ['الهاتف', o.phone],
              ['المنطقة', o.area],
              ['العنوان', o.address],
              for (final l in o.lines) ['${l.quantity} × ${l.name}', money(l.total)],
              [
                o.paymentRef.isEmpty ? 'حصّل من الزبون' : 'مدفوع شام كاش',
                money(o.total)
              ],
              if (repo.isAdmin) ['السائق', o.driverName],
            ]),
            OrderTimeline(o.status),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => callPhone(context, o.phone),
                    icon: const Icon(Icons.call, color: gold),
                    label: const Text('اتصل'),
                  ),
                ),
                if (o.location.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => openLink(context, o.location),
                      icon: const Icon(Icons.map, color: gold),
                      label: const Text('الخريطة'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (o.status == BookingStatus.onTheWay)
              FilledButton.icon(
                onPressed: () => repo.setStatus(o, BookingStatus.delivered),
                icon: const Icon(Icons.done_all),
                label: const Text('وصّلت الطلب'),
              )
            else
              FilledButton.icon(
                onPressed: () => repo.setStatus(o, BookingStatus.onTheWay),
                icon: const Icon(Icons.two_wheeler),
                label: const Text('استلمت الطلب وطلعت'),
              ),
          ],
        ),
      );
}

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
          tool(Icons.group, 'المطاعم المشتركة', () {
            openRole(context, repo, 'المطاعم',
                (_) => SubscribersScreen(repo: repo));
          }),
          tool(Icons.two_wheeler, 'سائقو الدليفري', () {
            openRole(context, repo, 'السائقون', (_) => DriversPage(repo: repo));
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
  const DriversPage({super.key, required this.repo});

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
                    leading: const Icon(Icons.two_wheeler, color: gold),
                    title: Text('${d['name']}'),
                    subtitle: Text('${d['phone']}'),
                    trailing: IconButton(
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
        for (final d in list)
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialog).pop(d),
            child: Text('${d['name']} - ${d['phone']}'),
          ),
      ],
    ),
  );
  if (chosen == null) return;
  final error = await repo.assignDriver(
      order, '${chosen['id']}', '${chosen['name']}');
  messenger.showSnackBar(SnackBar(content: Text(error ?? 'انبعت للسائق')));
}
