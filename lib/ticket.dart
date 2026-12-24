import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'repository.dart';
import 'theme.dart';
import 'widgets.dart';

/// الحجز على شكل تذكرة ذهبية فيها رمز QR.
class Ticket extends StatelessWidget {
  final Repository repo;
  final Booking booking;
  final bool forOwner;
  const Ticket(
      {super.key,
      required this.repo,
      required this.booking,
      required this.forOwner});

  Widget cell(String label, String value) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  static String left(DateTime time) {
    final d = time.difference(DateTime.now());
    if (d.isNegative) return 'حان وقت حجزك';
    if (d.inDays > 0) return 'باقي ${d.inDays} يوم و${d.inHours % 24} ساعة';
    if (d.inHours > 0) {
      return 'باقي ${d.inHours} ساعة و${d.inMinutes % 60} دقيقة';
    }
    return 'باقي ${d.inMinutes} دقيقة';
  }

  Widget notch(bool right) => Container(
        width: 12,
        height: 24,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: right
              ? const BorderRadius.horizontal(left: Radius.circular(12))
              : const BorderRadius.horizontal(right: Radius.circular(12)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final parts = b.occasion.split(' + ');
    final live = b.status == BookingStatus.pending ||
        b.status == BookingStatus.confirmed;
    final code = 'BA-${b.number}';
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold.withAlpha(130)),
        gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF2C2A24), Color(0xFF191D27), Color(0xFF2A261C)]),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(width: 46, height: 46, child: Picture(b.venue.name)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.venue.name,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                          Text('${b.venue.area} · ${repo.rating(b.venue)}',
                              style: const TextStyle(
                                  color: muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: brand,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: gold),
                    ),
                    child: Text('${b.status.label} · رقم الحجز #${b.number}',
                        style: const TextStyle(color: gold, fontSize: 13)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  cell('التاريخ', formatDate(b.time)),
                  cell('الساعة', '${b.time.hour}:00'),
                ]),
                Row(children: [
                  cell('الأشخاص', '${b.guests}'),
                  cell('الطاولة', 'رقم ${b.table.number} - ${b.table.place}'),
                ]),
                Row(children: [
                  cell('المناسبة', '★ ${parts.first}'),
                  if (forOwner) cell('الزبون', '${b.name}\n${b.phone}'),
                ]),
                if (parts.length > 1)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: gold.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gold.withAlpha(70)),
                    ),
                    child: Text('🎁 إضافة احتفالية: ${parts.skip(1).join(' + ')}'),
                  ),
                if (b.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('ملاحظة: ${b.note}'),
                  ),
                if (live)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: StreamBuilder<int>(
                      stream: Stream.periodic(
                          const Duration(minutes: 1), (i) => i),
                      builder: (_, __) => Text('⏳ ${left(b.time)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: gold)),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              notch(true),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < c.maxWidth ~/ 11; i++)
                        Container(
                            width: 6, height: 1.5, color: gold.withAlpha(150)),
                    ],
                  ),
                ),
              ),
              notch(false),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                // داكن على فاتح حتى تقرأه كل الكاميرات
                if (live)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        gradient: goldGradient,
                        borderRadius: BorderRadius.circular(14)),
                    child: CustomPaint(
                      size: const Size.square(120),
                      painter: _QrPainter(
                          '$code | ${b.venue.name} | ${formatDate(b.time)} ${b.time.hour}:00'),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(code,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(letterSpacing: 2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0F121A);
    for (final e in Barcode.qrCode()
        .make(data, width: size.width, height: size.height)) {
      if (e is BarcodeBar && e.black) {
        canvas.drawRect(
            Rect.fromLTWH(e.left, e.top, e.width + 0.3, e.height + 0.3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
