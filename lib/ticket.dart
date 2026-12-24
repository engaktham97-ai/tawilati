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

  Widget column(List<(String, String)> rows) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(color: muted, fontSize: 11)),
                    Text(value,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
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
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: brand,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: gold),
                      ),
                      child: Text('${b.status.label} • رقم الحجز ${b.number}',
                          style: const TextStyle(color: gold, fontSize: 11)),
                    ),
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
                    const SizedBox(width: 10),
                    SizedBox(
                        width: 44, height: 44, child: Picture(b.venue.name)),
                  ],
                ),
                Divider(color: gold.withAlpha(60), height: 22),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      column([
                        ('التاريخ', formatDate(b.time)),
                        ('الساعة', '${b.time.hour}:00'),
                        ('الأشخاص', '${b.guests}'),
                      ]),
                      Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: line),
                      column([
                        ('المناسبة', parts.first),
                        (
                          'الطاولة',
                          'رقم ${b.table.number} • ${b.table.place}'
                        ),
                        if (forOwner)
                          ('الزبون', '${b.name}\n${b.phone}')
                        else
                          ('الحالة', b.status.label),
                      ]),
                    ],
                  ),
                ),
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
                if (live)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: const Color(0xFF151A24),
                        border: Border.all(color: gold.withAlpha(110)),
                        borderRadius: BorderRadius.circular(16)),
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
    final paint = Paint()..color = gold;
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
