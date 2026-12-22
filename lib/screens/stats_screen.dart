import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';

class StatsScreen extends StatelessWidget {
  final Repository repo;
  const StatsScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    final live = repo.requests.where((r) =>
        r.status != BookingStatus.rejected &&
        r.status != BookingStatus.cancelled);
    final bookings = live.whereType<Booking>().toList();
    final orders = live.whereType<Order>().toList();
    final counts = <String, int>{};
    for (final o in orders) {
      for (final l in o.lines) {
        counts[l.name] = (counts[l.name] ?? 0) + l.quantity;
      }
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sales = orders
        .where((o) => o.status == BookingStatus.delivered)
        .fold<int>(0, (sum, o) => sum + o.subtotal);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: cardBox(),
          child: DetailRows([
            ['الحجوزات', '${bookings.length}'],
            ['الأشخاص', '${bookings.fold<int>(0, (s, b) => s + b.guests)}'],
            ['طلبات التوصيل', '${orders.length}'],
            ['مبيعات الطلبات الواصلة', money(sales)],
          ]),
        ),
        const SizedBox(height: 16),
        Text('الأكثر طلباً', style: Theme.of(context).textTheme.titleMedium),
        if (top.isEmpty) const Text('لا توجد طلبات بعد'),
        for (final e in top.take(5))
          ListTile(title: Text(e.key), trailing: Text('${e.value}')),
      ],
    );
  }
}
