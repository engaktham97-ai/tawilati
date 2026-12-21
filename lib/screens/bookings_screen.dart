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
    if (repo.requests.isEmpty) {
      return const Center(child: Text('لا توجد حجوزات أو طلبات بعد'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final r in repo.requests.reversed) card(r)],
    );
  }

  Widget card(Request r) {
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
          Text(r.status.label, style: const TextStyle(color: gold)),
          if (forOwner && r.status == BookingStatus.pending) ...[
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => repo.setStatus(r, BookingStatus.confirmed),
              child: const Text('تأكيد'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => repo.setStatus(r, BookingStatus.rejected),
              child: const Text('رفض'),
            ),
          ],
        ],
      ),
    );
  }
}
