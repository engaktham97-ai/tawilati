import 'package:flutter/material.dart';

import 'photos.dart';
import 'theme.dart';

/// معرّف صورة رمز شام كاش للمكان.
String qrId(String venue) => photoId(venue, 'shamcash-qr');

/// اختيار الدفع: كاش أو شام كاش مع رمز المحل.
class PaySection extends StatelessWidget {
  final String venue;
  final String account; // رقم الحساب إن وضعه صاحب المحل
  final bool shamCash;
  final String cashLabel;
  final String? amount;
  final TextEditingController reference;
  final ValueChanged<bool> onChanged;
  const PaySection(
      {super.key,
      required this.venue,
      required this.account,
      required this.shamCash,
      required this.cashLabel,
      required this.reference,
      required this.onChanged,
      this.amount});

  Widget option(String label, IconData icon, bool value) => ChoiceChip(
        avatar: Icon(icon, size: 18, color: shamCash == value ? gold : muted),
        label: Text(label),
        showCheckmark: false,
        selected: shamCash == value,
        selectedColor: brand,
        onSelected: (_) => onChanged(value),
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('طريقة الدفع'),
          Wrap(
            spacing: 8,
            children: [
              option(cashLabel, Icons.payments_outlined, false),
              option('شام كاش', Icons.qr_code, true),
            ],
          ),
          if (shamCash) ...[
            const SizedBox(height: 8),
            Text(
                amount == null
                    ? 'امسح الرمز أو صوّر الشاشة وحوّل من تطبيق شام كاش'
                    : 'حوّل $amount: امسح الرمز أو صوّر الشاشة',
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: Photo(
                  qrId(venue),
                  fit: BoxFit.contain,
                  fallback: const Center(
                      child: Text('المحل لسا ما ضاف رمز شام كاش',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted))),
                ),
              ),
            ),
            if (account.isNotEmpty)
              Center(
                child: SelectableText(account,
                    style: const TextStyle(color: gold, fontSize: 15)),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: reference,
              decoration:
                  const InputDecoration(labelText: 'رقم عملية التحويل'),
            ),
          ],
          const SizedBox(height: 8),
        ],
      );
}
