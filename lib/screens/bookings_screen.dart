import 'package:flutter/material.dart';

import '../models.dart';
import '../anim.dart';
import '../empty_state.dart';
import '../repository.dart';
import '../theme.dart';
import '../verification.dart';
import '../voice.dart';
import '../invoice.dart';
import '../share.dart';
import '../ticket.dart';
import '../widgets.dart';
import 'inner.dart' show PageShell, openScreen;
import 'role_screens.dart';
import 'venue_screen.dart';

class BookingsScreen extends StatelessWidget {
  final Repository repo;
  final bool forOwner;
  final VoidCallback? onExplore; // زر «اطلب حجز» في الصفحة الفارغة
  const BookingsScreen(
      {super.key,
      required this.repo,
      required this.forOwner,
      this.onExplore});

  /// القادم: ما زال قيد التنفيذ، والحجز لم يمضِ وقته.
  static bool upcoming(Request r) {
    final open = r.status == BookingStatus.pending ||
        r.status == BookingStatus.confirmed ||
        r.status == BookingStatus.onTheWay;
    return open &&
        (r is! Booking ||
            r.time.isAfter(DateTime.now().subtract(const Duration(hours: 2))));
  }

  @override
  Widget build(BuildContext context) {
    final all = forOwner
        ? repo.managedRequests
            .where((r) => !(repo.isAdmin && r.adminHidden))
            .toList()
        : repo.myRequests;
    final next = all.where(upcoming).toList();
    final past = all.where((r) => !upcoming(r)).toList();
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // تبويبات بدون أي إطار: كتابة وتحتها خط صغير
          const TabBar(
            dividerColor: Colors.transparent,
            labelColor: gold,
            unselectedLabelColor: muted,
            indicatorSize: TabBarIndicatorSize.label,
            indicator: UnderlineTabIndicator(
                borderSide: BorderSide(color: gold, width: 2)),
            labelStyle: TextStyle(
                fontFamily: 'Plex', fontSize: 15, fontWeight: FontWeight.w700),
            tabs: [
              Tab(height: 40, text: 'حجوزات قادمة'),
              Tab(height: 40, text: 'حجوزات سابقة')
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                page(
                    context,
                    next,
                    EmptyState(
                      icon: Icons.calendar_today,
                      title: 'لا توجد حجوزات قادمة',
                      text: 'قم بطلب حجز لمشاهدته وتتبع حالته',
                      button: forOwner ? null : 'اطلب حجز',
                      onPressed: onExplore,
                    )),
                page(
                    context,
                    past,
                    const EmptyState(
                      icon: Icons.history,
                      title: 'لا توجد حجوزات سابقة',
                      text: 'الحجوزات والطلبات المنتهية بتظهر هون',
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget page(BuildContext context, List<Request> list, Widget empty) =>
      RefreshCup(
        onRefresh: repo.refresh,
        children: [
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 90), child: empty),
          for (final (i, r) in list.reversed.indexed)
            FadeSlideIn(
                index: i,
                // صاحب المكان بيحتاج أزرار القبول مباشرة، والزبون بيشوف إشعار صغير
                child: forOwner ? card(context, r) : notice(context, r)),
        ],
      );

  /// سطر صغير مثل الإشعار، وبالضغط عليه تفتح كل التفاصيل.
  Widget notice(BuildContext context, Request r) {
    final color = switch (r.status) {
      BookingStatus.pending => warning,
      BookingStatus.rejected || BookingStatus.cancelled => danger,
      _ => success,
    };
    final when = r is Booking
        ? '${formatDate(r.time)} • ${clockOf(r.time)}'
        : 'طلب رقم ${r.number}';
    return FrostCard(
      child: InkWell(
                onTap: () => openDetails(context, r),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                          r is Booking
                              ? Icons.event_available
                              : Icons.delivery_dining,
                          color: gold,
                          size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${r.title} • ${r.statusText}',
                                style: TextStyle(
                                    color: color,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)),
                            Text('${r.venue.name} • $when',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: muted, size: 20),
                    ],
                  ),
                ),
      ),
    );
  }

  void openDetails(BuildContext context, Request r) => openScreen(
      context,
      ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          // آخر نسخة من الطلب حتى تتحدّث حالته وهو مفتوح
          final current = repo.myRequests.firstWhere(
              (x) => r.id.isNotEmpty && x.id == r.id,
              orElse: () => r);
          return PageShell(
            title: 'تفاصيل ${current.title}',
            subtitle: current.venue.name,
            tab: 3,
            children: [card(context, current)],
          );
        },
      ));

  /// المدير بيشيل من سجله الطلبات اللي خلصت. بتضل محفوظة عند الزبون.
  Future<void> hide(BuildContext context, Request r) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('حذف ${r.title} رقم ${r.number}؟'),
        content: const Text('بينشال من سجلك كمدير. ما بينشال من عند الزبون.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('رجوع')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('احذف')),
        ],
      ),
    );
    if (yes != true) return;
    final error = await repo.hideForAdmin(r);
    messenger.showSnackBar(
        SnackBar(content: Text(error ?? 'انحذف من سجلك')));
  }

  Widget card(BuildContext context, Request r) {
    final ticket = r is Booking;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: ticket ? EdgeInsets.zero : const EdgeInsets.all(12),
      decoration: ticket ? null : cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (r is Booking) ...[
            Ticket(repo: repo, booking: r, forOwner: forOwner),
            const SizedBox(height: 8),
            if (!forOwner) ticketActions(context, r),
          ] else ...[
            Text('${r.title} رقم ${r.number} - ${r.venue.name}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DetailRows([
              if (forOwner) ['صاحب الطلب', '${r.name} - ${r.phone}'],
              if (forOwner && r is Order && r.location.contains('q='))
                ['الإحداثيات', r.location.split('q=').last],
              ...r.details,
              if (r.note.isNotEmpty) ['ملاحظة', r.note],
            ]),
          ],
          if (r is Order &&
              r.status != BookingStatus.rejected &&
              r.status != BookingStatus.cancelled)
            OrderTimeline(r.status),
          if (!ticket)
            Text(r.statusText, style: const TextStyle(color: gold)),
          if (forOwner &&
              r is Order &&
              r.stage.isEmpty &&
              (r.status == BookingStatus.pending ||
                  r.status == BookingStatus.confirmed))
            OutlinedButton.icon(
              onPressed: () => askFee(context, repo, r),
              icon: const Icon(Icons.payments, color: gold),
              label: Text(r.priced
                  ? 'عدّل أجرة التوصيل (${money(r.fee)})'
                  : 'شوف مكان الزبون وحدد الأجرة'),
            ),
          if (forOwner && r is Order && r.priced)
            Text(
                'للمندوب ${money(r.courierDue)} · ${r.appFee < 0 ? 'مساهمة ريفو' : 'عمولة ريفو'} ${money(r.appFee.abs())}'),
          if (r is Order && r.hasVoice) VoiceButton(requestId: r.id),
          if (r is Order && r.driverName.isNotEmpty)
            Row(children: [
              Flexible(child: Text('الدليفري: ${r.driverName}')),
              VerifyBadge(repo.badgeOf(r.driver)),
            ]),
          if (forOwner && repo.badgeOf(r.uid) == 'customer')
            const Row(children: [
              Text('حساب الزبون موثّق'),
              VerifyBadge('customer'),
            ]),
          if (forOwner &&
              r is Order &&
              (r.status == BookingStatus.pending ||
                  r.status == BookingStatus.confirmed))
            OutlinedButton.icon(
              onPressed: () => pickDriver(context, repo, r),
              icon: const Icon(Icons.two_wheeler, color: gold),
              label: Text(r.driver.isEmpty ? 'أرسل للدليفري' : 'غيّر السائق'),
            ),
          if (r.review.isNotEmpty) Text('«${r.review}»'),
          if (forOwner && r is Order && r.location.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => openLink(context, r.location),
              icon: const Icon(Icons.map, color: gold),
              label: const Text('فتح موقع التوصيل على الخريطة'),
            ),
          if (!ticket || forOwner) InvoiceButtons(r),
          if (forOwner && repo.isAdmin && !upcoming(r) && !r.adminHidden)
            TextButton.icon(
              onPressed: () => hide(context, r),
              icon: const Icon(Icons.delete_outline, color: danger),
              label: const Text('احذف من سجلي',
                  style: TextStyle(color: danger)),
            ),
          if (!ticket && !forOwner && r.venue.phone.isNotEmpty)
            TextButton.icon(
              onPressed: () =>
                  openWhatsApp(context, requestText(r), r.venue.phone),
              icon: const Icon(Icons.chat),
              label: const Text('واتساب للمكان'),
            ),
          if (!forOwner && r is Order)
            TextButton.icon(
              onPressed: () => reorder(context, r),
              icon: const Icon(Icons.replay),
              label: const Text('اطلب نفس الطلب'),
            ),
          if (!ticket &&
              !forOwner &&
              (r.status == BookingStatus.confirmed ||
                  r.status == BookingStatus.delivered))
            TextButton.icon(
              onPressed: () => askReview(context, r),
              icon: const Icon(Icons.edit),
              label: const Text('اكتب رأيك'),
            ),
          if (!forOwner &&
              (r.status == BookingStatus.pending ||
                  r is Order &&
                      r.stage.isEmpty &&
                      r.status == BookingStatus.confirmed))
            TextButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.cancelled),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('إلغاء'),
            ),
          if (!forOwner &&
              (r.status == BookingStatus.confirmed ||
                  r.status == BookingStatus.delivered))
            ratingBox(context, r),
          if (forOwner &&
              r is Order &&
              r.ready &&
              r.status == BookingStatus.confirmed)
            FilledButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.onTheWay),
              icon: const Icon(Icons.two_wheeler),
              label: const Text('طلع التوصيل'),
            ),
          if (forOwner && r.status == BookingStatus.onTheWay)
            FilledButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.delivered),
              icon: const Icon(Icons.done_all),
              label: const Text('تم التوصيل'),
            ),
          if (forOwner &&
              r is Booking &&
              r.status == BookingStatus.confirmed &&
              DateTime.now()
                  .isAfter(r.time.add(const Duration(minutes: 15))))
            OutlinedButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.cancelled,
                  noShow: true),
              icon: const Icon(Icons.person_off),
              label: const Text('الزبون ما إجا، حرّر الطاولة'),
            ),
          if (forOwner && r.status == BookingStatus.pending) ...[
            if (r is Order && r.paymentRef.isNotEmpty)
              const Text('تأكد من وصول التحويل على شام كاش قبل التأكيد'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => acceptRequest(context, repo, r),
              icon: const Icon(Icons.check_circle),
              label: const Text('تأكيد'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => rejectRequest(context, repo, r),
              icon: const Icon(Icons.close),
              label: const Text('رفض'),
            ),
          ],
        ],
      ),
    );
  }

  Widget pill(IconData icon, String label, VoidCallback onTap) =>
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          shape: const StadiumBorder(),
          backgroundColor: cardColor,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 16, color: gold),
        label: Text(label, style: const TextStyle(fontSize: 12)),
      );

  Widget ticketActions(BuildContext context, Request r) {
    final invoice = InvoiceButtons(r);
    final map = repo.mapLink(r.venue);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        if (map != null)
          pill(Icons.location_on, 'موقع المكان', () => openLink(context, map)),
        if (r.venue.phone.isNotEmpty)
          pill(Icons.chat, 'واتساب للمكان',
              () => openWhatsApp(context, requestText(r), r.venue.phone)),
        pill(Icons.print, 'طباعة التذكرة', () => invoice.printIt(context)),
        pill(Icons.picture_as_pdf, 'فاتورة PDF', () => invoice.share(context)),
      ],
    );
  }

  Widget ratingBox(BuildContext context, Request r) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: cardBox(),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => askReview(context, r),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تقييمك للمكان',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('اكتب رأيك أو ملاحظاتك',
                        style: TextStyle(color: muted, fontSize: 11)),
                  ],
                ),
              ),
            ),
            for (var i = 1; i <= 5; i++)
              InkResponse(
                onTap: () => repo.rate(r, i),
                child: Icon(i <= r.stars ? Icons.star : Icons.star_border,
                    color: gold, size: 26),
              ),
          ],
        ),
      );

  /// يعيد تعبئة السلة بأسعار اليوم، ويتجاهل ما خلص.
  void reorder(BuildContext context, Order order) {
    final menu = {for (final i in repo.menuOf(order.venue)) i.name: i};
    final lines = [
      for (final l in order.lines)
        if (menu[l.name] case final item? when item.available && item.price > 0)
          OrderLine(l.name, item.price, l.quantity, l.note),
    ];
    if (lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الأصناف مو متوفرة هلق')));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          VenueScreen(repo: repo, venue: order.venue, initialCart: lines),
    ));
  }

  Future<void> askReview(BuildContext context, Request r) async {
    var text = r.review;
    final result = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('رأيك'),
        content: TextFormField(
          initialValue: text,
          maxLines: 3,
          maxLength: 200,
          onChanged: (v) => text = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) await repo.writeReview(r, result);
  }
}

const rejectReasons = [
  'المنتج غير متوفر حالياً',
  'المطعم مزدحم جداً',
  'المطعم مغلق',
  'لا يمكن تجهيز الطلب حالياً',
  'مشكلة تقنية',
  'سبب آخر',
];

/// يسأل عن السبب ثم يرفض. الرجوع بدون اختيار ما بيرفض.
Future<void> rejectRequest(
    BuildContext context, Repository repo, Request request) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: const Text('سبب الرفض'),
      children: [
        for (final r in rejectReasons)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, r), child: Text(r)),
      ],
    ),
  );
  if (reason == null) return;
  await repo.setStatus(request, BookingStatus.rejected, reason: reason);
}

/// يفتح مكان الزبون على خرائط جوجل.
void openCustomerPlace(BuildContext context, Repository repo, Order order) {
  final point = repo.parseLink(order.location);
  openLink(
      context,
      point != null
          ? repo.routeLink(order, point.$1, point.$2)
          : order.location.isNotEmpty
              ? order.location
              : Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': '${order.address}، ${order.area}، سوريا',
                }).toString());
}

/// صاحب المطعم بيشوف المكان وبيكتب الأجرة. يرجع true إذا انحفظت.
Future<bool> askFee(
    BuildContext context, Repository repo, Order order) async {
  var text = order.priced ? '${order.fee}' : '';
  final km = repo.roadKm(order);
  final messenger = ScaffoldMessenger.of(context);
  final fee = await showDialog<int>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, update) {
        final value = int.tryParse(text.trim().replaceAllMapped(
            RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}'));
        return AlertDialog(
          title: const Text('أجرة التوصيل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${order.area} - ${order.address}'),
                if (order.location.isEmpty)
                  const Text('الزبون ما أرفق موقع، اعتمد على العنوان',
                      style: TextStyle(color: muted, fontSize: 12)),
                if (km != null)
                  Text('المسافة حوالي ${km.toStringAsFixed(1)} كم'),
                if (order.hasVoice) VoiceButton(requestId: order.id),
                TextButton.icon(
                  onPressed: () => openCustomerPlace(dialog, repo, order),
                  icon: const Icon(Icons.map),
                  label: const Text('افتح المكان بخرائط جوجل'),
                ),
                TextFormField(
                  initialValue: text,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'الأجرة (0 = مجاني)'),
                  onChanged: (v) => update(() => text = v),
                ),
                if (value != null && value >= 0)
                  Text('المجموع: ${money(order.subtotal + value)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('رجوع')),
            FilledButton(
                onPressed: value == null || value < 0
                    ? null
                    : () => Navigator.pop(dialog, value),
                child: const Text('حفظ')),
          ],
        );
      },
    ),
  );
  if (fee == null) return false;
  final error = await repo.setFee(order, fee);
  if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(error)));
    return false;
  }
  return true;
}

/// قبول الطلب: إذا الأجرة لسا ما انحددت بيسأل عنها أولاً.
Future<void> acceptRequest(
    BuildContext context, Repository repo, Request request) async {
  if (request is Order && !request.ready) {
    if (!await askFee(context, repo, request)) return;
  }
  await repo.setStatus(request, BookingStatus.confirmed);
}

/// صفحة طلب أو حجز واحد، بتتحدّث لحالها.
class RequestPage extends StatelessWidget {
  final Repository repo;
  final Request request;
  final bool forOwner;
  const RequestPage(
      {super.key,
      required this.repo,
      required this.request,
      required this.forOwner});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text('${request.title} رقم ${request.number}'),
            backgroundColor: bg),
        body: ListenableBuilder(
          listenable: repo,
          builder: (context, _) {
            final current = repo.requests.firstWhere(
                (x) => request.id.isNotEmpty && x.id == request.id,
                orElse: () => request);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BookingsScreen(repo: repo, forOwner: forOwner)
                    .card(context, current),
              ],
            );
          },
        ),
      );
}
