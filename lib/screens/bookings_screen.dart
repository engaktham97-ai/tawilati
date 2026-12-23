import 'package:flutter/material.dart';

import '../models.dart';
import '../anim.dart';
import '../repository.dart';
import '../theme.dart';
import '../invoice.dart';
import '../share.dart';
import '../widgets.dart';
import 'venue_screen.dart';

class BookingsScreen extends StatelessWidget {
  final Repository repo;
  final bool forOwner;
  const BookingsScreen({super.key, required this.repo, required this.forOwner});

  @override
  Widget build(BuildContext context) {
    final list = forOwner ? repo.managedRequests : repo.myRequests;
    return RefreshCup(
      onRefresh: repo.refresh,
      children: [
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 120),
            child: Column(
              children: [
                Icon(Icons.receipt_long, size: 64, color: line),
                SizedBox(height: 12),
                Text('لا توجد حجوزات أو طلبات بعد'),
              ],
            ),
          ),
        for (final (i, r) in list.reversed.indexed)
          FadeSlideIn(index: i, child: card(context, r)),
      ],
    );
  }

  Widget card(BuildContext context, Request r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${r.title} رقم ${r.number} - ${r.venue.name}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          DetailRows([
            if (forOwner) ['الزبون', '${r.name} - ${r.phone}'],
            ...r.details,
            if (r.note.isNotEmpty) ['ملاحظة', r.note],
          ]),
          if (r is Order &&
              r.status != BookingStatus.rejected &&
              r.status != BookingStatus.cancelled)
            OrderTimeline(r.status),
          Text(r.status.label, style: const TextStyle(color: gold)),
          if (r.review.isNotEmpty) Text('«${r.review}»'),
          if (forOwner && r is Order && r.location.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => openLink(context, r.location),
              icon: const Icon(Icons.map, color: gold),
              label: const Text('موقع الزبون عالخريطة'),
            ),
          InvoiceButtons(r),
          if (!forOwner && r.venue.phone.isNotEmpty)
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
          if (!forOwner &&
              (r.status == BookingStatus.confirmed ||
                  r.status == BookingStatus.delivered))
            TextButton.icon(
              onPressed: () => askReview(context, r),
              icon: const Icon(Icons.edit),
              label: const Text('اكتب رأيك'),
            ),
          if (!forOwner && r.status == BookingStatus.pending)
            TextButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.cancelled),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('إلغاء'),
            ),
          if (!forOwner &&
              (r.status == BookingStatus.confirmed ||
                  r.status == BookingStatus.delivered))
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('قيّم:'),
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => repo.rate(r, i),
                    icon: Icon(i <= r.stars ? Icons.star : Icons.star_border,
                        color: gold),
                  ),
              ],
            ),
          if (forOwner && r is Order && r.status == BookingStatus.confirmed)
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
          if (forOwner && r.status == BookingStatus.pending) ...[
            if (r is Order && r.paymentRef.isNotEmpty)
              const Text('تأكد من وصول التحويل على شام كاش قبل التأكيد'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.confirmed),
              icon: const Icon(Icons.check_circle),
              label: const Text('تأكيد'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => repo.setStatus(r, BookingStatus.rejected),
              icon: const Icon(Icons.close),
              label: const Text('رفض'),
            ),
          ],
        ],
      ),
    );
  }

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
