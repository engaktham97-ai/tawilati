import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';

class BookingsScreen extends StatelessWidget {
  final Repository repo;
  final bool forOwner;
  const BookingsScreen({super.key, required this.repo, required this.forOwner});

  @override
  Widget build(BuildContext context) {
    if (repo.bookings.isEmpty) {
      return const Center(child: Text('لا توجد حجوزات بعد'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final b in repo.bookings.reversed) card(b)],
    );
  }

  Widget card(Booking b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(b.venue.name,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(
              '${formatDate(b.time)} - ${b.time.hour}:00 - ${b.guests} أشخاص'),
          if (forOwner) Text('${b.name} - ${b.phone}'),
          Text(b.status.label, style: const TextStyle(color: gold)),
          if (forOwner && b.status == BookingStatus.pending) ...[
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => repo.setStatus(b, BookingStatus.confirmed),
              child: const Text('تأكيد'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => repo.setStatus(b, BookingStatus.rejected),
              child: const Text('رفض'),
            ),
          ],
        ],
      ),
    );
  }
}
