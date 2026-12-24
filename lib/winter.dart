import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'appearance.dart';

/// خلفية التطبيق المتحركة: سماء حسب الوقت، وحبّات حسب الفصل، وفوانيس بالليل،
/// وبتتطاير لما تلمس الشاشة.
class WinterScene extends StatefulWidget {
  final Widget child;
  final bool hidden; // الصفحة لها خلفيتها الخاصة
  final String? force; // مثلاً بخار القهوة بصفحة الكافيه
  const WinterScene(
      {super.key, required this.child, this.hidden = false, this.force});

  @override
  State<WinterScene> createState() => _WinterSceneState();
}

class _Touch {
  Offset at = Offset.zero;
  bool down = false;
  DateTime released = DateTime(2000);

  double get strength {
    if (down) return 1;
    final ms = DateTime.now().difference(released).inMilliseconds;
    return ms >= 800 ? 0 : 1 - ms / 800;
  }

  /// يبعد الحبة عن مكان الإصبع.
  Offset push(Offset p) {
    final s = strength;
    if (s == 0) return p;
    final d = p - at;
    final dist = d.distance;
    if (dist >= 110 || dist < 0.5) return p;
    return p + d / dist * ((110 - dist) * 0.8 * s);
  }
}

class _WinterSceneState extends State<WinterScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))
        ..repeat();
  final _Touch touch = _Touch();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void release() {
    touch.down = false;
    touch.released = DateTime.now();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          touch.at = e.localPosition;
          touch.down = true;
        },
        onPointerMove: (e) => touch.at = e.localPosition,
        onPointerUp: (_) => release(),
        onPointerCancel: (_) => release(),
        child: Stack(
          children: [
            if (!widget.hidden)
              Positioned.fill(
                child: ValueListenableBuilder<String>(
                  valueListenable: backdrop,
                  builder: (_, chosen, __) => chosen == 'none'
                      ? const SizedBox.shrink()
                      : RepaintBoundary(
                          child: CustomPaint(
                            painter: _ScenePainter(
                                controller, touch, widget.force ?? chosen),
                          ),
                        ),
                ),
              ),
            Positioned.fill(child: widget.child),
          ],
        ),
      );
}

class _ScenePainter extends CustomPainter {
  final Animation<double> t;
  final _Touch touch;
  final String mode;
  _ScenePainter(this.t, this.touch, this.mode) : super(repaint: t);

  static final TextPainter _name = TextPainter(
    text: const TextSpan(
      text: 'Booking Advisor',
      style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 44,
          fontWeight: FontWeight.w900,
          color: Color(0x14E0B75A)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// بالتلقائي: الشتا ثلج ومطر بالتناوب، والربيع ورد، والخريف ورق.
  static String seasonal(DateTime now) {
    final m = now.month;
    if (m == 12 || m <= 2) return now.day.isEven ? 'snow' : 'rain';
    if (m <= 5) return 'petals';
    if (m <= 8) return 'sparks';
    return 'leaves';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final v = t.value;
    final now = DateTime.now();
    final night = now.hour >= 18 || now.hour < 6;
    final kind = mode == 'auto' ? seasonal(now) : mode;

    night ? moonAndStars(canvas, size, v) : sunAndClouds(canvas, size, v);

    // اسم التطبيق يطفو
    for (var i = 0; i < 3; i++) {
      final wave = math.sin(2 * math.pi * (v * 2 + i / 3));
      canvas.save();
      canvas.translate(w / 2 + wave * 30, h * (0.22 + i * 0.27));
      canvas.rotate(-0.18);
      _name.paint(canvas, Offset(-_name.width / 2, -_name.height / 2));
      canvas.restore();
    }

    if (kind == 'snow') paintWinterGround(canvas, size, 0.55);

    switch (kind) {
      case 'rain':
        rain(canvas, size, v);
      case 'steam':
        steam(canvas, size, v);
      case 'lanterns':
        break;
      default:
        falling(canvas, size, v, kind);
    }

    if (mode == 'lanterns' || (mode == 'auto' && night)) {
      lanterns(canvas, size, v);
    }
  }

  void moonAndStars(Canvas canvas, Size size, double v) {
    final random = math.Random(3);
    for (var i = 0; i < 40; i++) {
      final p = Offset(random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.6);
      final blink = 0.5 + 0.5 * math.sin(2 * math.pi * (v * 8 + i / 7));
      canvas.drawCircle(p, 0.8 + random.nextDouble(),
          Paint()..color = Color.fromARGB((40 + 130 * blink).round(), 244, 239, 230));
    }
    final c = Offset(size.width * 0.14, 62);
    canvas.drawCircle(c, 34, Paint()..color = const Color(0x18E0B75A));
    canvas.drawPath(
        Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: c, radius: 20)),
            Path()
              ..addOval(Rect.fromCircle(
                  center: c + const Offset(10, -6), radius: 18))),
        Paint()..color = const Color(0x99F1D9A0));
  }

  void sunAndClouds(Canvas canvas, Size size, double v) {
    final c = Offset(size.width * 0.14, 62);
    final pulse = 1 + 0.08 * math.sin(2 * math.pi * v * 6);
    canvas.drawCircle(c, 44 * pulse, Paint()..color = const Color(0x14E0B75A));
    canvas.drawCircle(c, 30 * pulse, Paint()..color = const Color(0x22E0B75A));
    canvas.drawCircle(c, 17, Paint()..color = const Color(0x99E0B75A));
    final cloud = Paint()..color = const Color(0x14F4EFE6);
    for (var i = 0; i < 3; i++) {
      final x = ((v + i / 3) % 1) * (size.width + 220) - 110;
      final y = 30.0 + i * size.height * 0.17;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 120, height: 34), cloud);
      canvas.drawCircle(Offset(x - 18, y - 10), 22, cloud);
      canvas.drawCircle(Offset(x + 20, y - 6), 17, cloud);
    }
  }

  /// ثلج أو ورد أو ورق شجر أو لمعات.
  void falling(Canvas canvas, Size size, double v, String kind) {
    final random = math.Random(11);
    final count = kind == 'snow' ? 55 : 28;
    for (var i = 0; i < count; i++) {
      final r = 1.4 + random.nextDouble() * 2.6;
      final laps = r > 2.8 ? 4 : 3;
      final p = (random.nextDouble() + v * laps) % 1;
      final x = random.nextDouble() * size.width +
          14 * math.sin(2 * math.pi * (v * 6 + i / 9));
      final at = touch.push(Offset(x, p * (size.height + 20) - 10));
      final paint = Paint();
      if (kind == 'snow') {
        canvas.drawCircle(at, r, paint..color = const Color(0x99F4EFE6));
      } else if (kind == 'sparks') {
        final blink = 0.5 + 0.5 * math.sin(2 * math.pi * (v * 12 + i / 5));
        paint.color = Color.fromARGB((30 + 150 * blink).round(), 224, 183, 90);
        canvas.drawCircle(at, r * 0.8, paint);
      } else {
        paint.color = kind == 'petals'
            ? (i.isEven ? const Color(0x99E8A0B0) : const Color(0x99F3C9D2))
            : (i.isEven ? const Color(0x99C8803A) : const Color(0x99A8572F));
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(2 * math.pi * (v * laps * 2) + i);
        final s = r * (kind == 'petals' ? 2.2 : 3);
        canvas.drawPath(
            Path()
              ..moveTo(-s, 0)
              ..quadraticBezierTo(0, -s * 0.8, s, 0)
              ..quadraticBezierTo(0, s * 0.8, -s, 0),
            paint);
        canvas.restore();
      }
    }
  }

  /// مطر ناعم وقطرات على الزجاج.
  void rain(Canvas canvas, Size size, double v) {
    final random = math.Random(5);
    final streak = Paint()
      ..color = const Color(0x40B8C4D6)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final p = (random.nextDouble() + v * (30 + i % 3 * 5)) % 1;
      final at = touch.push(Offset(
          random.nextDouble() * size.width, p * (size.height + 40) - 20));
      canvas.drawLine(at, at + const Offset(-3, 14), streak);
    }
    for (var i = 0; i < 16; i++) {
      final slide = (random.nextDouble() + v * 2) % 1;
      final at = touch.push(Offset(
          random.nextDouble() * size.width, slide * (size.height + 30) - 15));
      final r = 2.5 + random.nextDouble() * 3;
      canvas.drawCircle(at, r, Paint()..color = const Color(0x30C8D4E6));
      canvas.drawCircle(at + Offset(-r * 0.3, -r * 0.3), r * 0.25,
          Paint()..color = const Color(0x80FFFFFF));
    }
  }

  /// بخار وحبّات قهوة طالعة.
  void steam(Canvas canvas, Size size, double v) {
    final random = math.Random(9);
    final vapor = Paint()
      ..color = const Color(0x22F4EFE6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final p = (v * 5 + i / 4) % 1;
      final x = size.width * (0.15 + i * 0.23);
      final y = size.height * (1 - p * 0.7);
      vapor.color = Color.fromARGB((50 * math.sin(math.pi * p)).round(), 244, 239, 230);
      canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + 22, y - 28, x, y - 56)
            ..quadraticBezierTo(x - 22, y - 84, x, y - 112),
          vapor);
    }
    for (var i = 0; i < 14; i++) {
      final p = (random.nextDouble() + v * 2) % 1;
      final at = touch.push(Offset(
          random.nextDouble() * size.width +
              16 * math.sin(2 * math.pi * (v * 4 + i / 6)),
          size.height * (1.05 - p * 1.1)));
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(2 * math.pi * v * 3 + i);
      canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 19),
          Paint()..color = const Color(0x808A5A34));
      canvas.drawLine(
          const Offset(0, -7),
          const Offset(0, 7),
          Paint()
            ..color = const Color(0x99E0B75A)
            ..strokeWidth = 1.4);
      canvas.restore();
    }
  }

  /// حبل أضوية وفوانيس عم تتمايل.
  void lanterns(Canvas canvas, Size size, double v) {
    final w = size.width;
    double sag(double x) => 4 + 16 * math.sin(math.pi * ((x / w * 3) % 1));
    final wire = Path()..moveTo(0, sag(0));
    for (var x = 6.0; x <= w; x += 6) {
      wire.lineTo(x, sag(x));
    }
    canvas.drawPath(
        wire,
        Paint()
          ..color = const Color(0x66A8A094)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    for (var i = 0; i < 14; i++) {
      final x = (i + 0.5) * w / 14;
      final glow = 0.5 + 0.5 * math.sin(2 * math.pi * (v * 10 + i / 4));
      final p = Offset(x, sag(x) + 5);
      canvas.drawCircle(p, 9,
          Paint()..color = Color.fromARGB((50 * glow).round(), 224, 183, 90));
      canvas.drawCircle(p, 3, Paint()..color = const Color(0xCCF1D9A0));
    }
    for (final (i, fx) in const [0.06, 0.9].indexed) {
      final swing = 0.14 * math.sin(2 * math.pi * (v * 8 + i / 2));
      canvas.save();
      canvas.translate(w * fx, 6);
      canvas.rotate(swing);
      canvas.drawLine(Offset.zero, const Offset(0, 46),
          Paint()..color = const Color(0x88A8A094));
      canvas.drawCircle(const Offset(0, 62), 30,
          Paint()..color = const Color(0x1CE0B75A));
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: const Offset(0, 62), width: 20, height: 28),
              const Radius.circular(9)),
          Paint()..color = const Color(0x99E0B75A));
      final cap = Paint()..color = const Color(0xCC8A6D33);
      canvas.drawRect(const Rect.fromLTWH(-7, 45, 14, 4), cap);
      canvas.drawRect(const Rect.fromLTWH(-7, 75, 14, 4), cap);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.mode != mode;
}

/// تلال ثلج وأشجار صنوبر. [scale] يصغّرها.
void paintWinterGround(Canvas canvas, Size size, double scale) {
  final w = size.width;
  final h = size.height;
  void hill(double top, Color color, double bend) {
    canvas.drawPath(
        Path()
          ..moveTo(0, h - top)
          ..quadraticBezierTo(w * 0.3, h - top - bend, w * 0.6, h - top)
          ..quadraticBezierTo(w * 0.85, h - top + bend, w, h - top - 10 * scale)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = color);
  }

  void tree(double x, double base, double s) {
    canvas.drawRect(
        Rect.fromLTWH(x - s * 0.06, base - s * 0.15, s * 0.12, s * 0.2),
        Paint()..color = const Color(0xFF4A3A30));
    for (var i = 0; i < 3; i++) {
      final y = base - s * 0.12 - i * s * 0.24;
      final half = s * (0.36 - i * 0.07);
      final tip = y - s * 0.42;
      canvas.drawPath(
          Path()
            ..moveTo(x - half, y)
            ..lineTo(x, tip)
            ..lineTo(x + half, y)
            ..close(),
          Paint()..color = const Color(0xFF26403B));
      // ثلج على رأس كل طبقة
      const k = 0.42;
      canvas.drawPath(
          Path()
            ..moveTo(x - half * k, tip + (y - tip) * k)
            ..lineTo(x, tip)
            ..lineTo(x + half * k, tip + (y - tip) * k)
            ..quadraticBezierTo(x, tip + (y - tip) * (k - 0.14), x - half * k,
                tip + (y - tip) * k)
            ..close(),
          Paint()..color = const Color(0xFFD9D4C8));
    }
  }

  hill(95 * scale, const Color(0xFF26252D), 36 * scale);
  tree(w * 0.1, h - 62 * scale, 95 * scale);
  tree(w * 0.23, h - 72 * scale, 65 * scale);
  tree(w * 0.82, h - 58 * scale, 105 * scale);
  tree(w * 0.94, h - 70 * scale, 70 * scale);
  hill(55 * scale, const Color(0xFF302E37), 22 * scale);
}
