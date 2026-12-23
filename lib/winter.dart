import 'dart:math' as math;

import 'package:flutter/material.dart';

/// الخلفية الشتوية الخاصة بالتطبيق: غيوم تمشي، ثلج يتساقط،
/// واسم التطبيق يطفو بهدوء، وأشجار مغطاة بالثلج في الأسفل.
class WinterScene extends StatefulWidget {
  final Widget child;
  final bool hidden; // الصفحة لها خلفيتها الخاصة
  const WinterScene({super.key, required this.child, this.hidden = false});

  @override
  State<WinterScene> createState() => _WinterSceneState();
}

class _WinterSceneState extends State<WinterScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          if (!widget.hidden)
            Positioned.fill(
              child: RepaintBoundary(
              child: CustomPaint(painter: _WinterPainter(controller)),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      );
}

class _WinterPainter extends CustomPainter {
  final Animation<double> t;
  _WinterPainter(this.t) : super(repaint: t);

  static final TextPainter _name = TextPainter(
    text: const TextSpan(
      text: 'Booking Advisor',
      style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 44,
          fontWeight: FontWeight.w900,
          color: Color(0x1F5F7A99)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final v = t.value;

    // غيوم
    final cloud = Paint()..color = const Color(0x40A9BCD3);
    for (var i = 0; i < 3; i++) {
      final x = ((v + i / 3) % 1) * (w + 220) - 110;
      final y = 30.0 + i * h * 0.17;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 120, height: 34), cloud);
      canvas.drawCircle(Offset(x - 18, y - 10), 22, cloud);
      canvas.drawCircle(Offset(x + 20, y - 6), 17, cloud);
    }

    // اسم التطبيق يطفو
    for (var i = 0; i < 3; i++) {
      final wave = math.sin(2 * math.pi * (v * 2 + i / 3));
      canvas.save();
      canvas.translate(w / 2 + wave * 30, h * (0.22 + i * 0.27));
      canvas.rotate(-0.18);
      _name.paint(canvas, Offset(-_name.width / 2, -_name.height / 2));
      canvas.restore();
    }

    // أرض وأشجار
    paintWinterGround(canvas, size, 0.55);

    // ثلج
    final random = math.Random(11);
    final snow = Paint()..color = const Color(0x9989A6C8);
    for (var i = 0; i < 55; i++) {
      final radius = 1.4 + random.nextDouble() * 2.6;
      final laps = radius > 2.8 ? 4 : 3;
      final p = (random.nextDouble() + v * laps) % 1;
      final x = random.nextDouble() * w +
          14 * math.sin(2 * math.pi * (v * 6 + i / 9));
      canvas.drawCircle(Offset(x, p * (h + 20) - 10), radius, snow);
    }
  }

  @override
  bool shouldRepaint(_WinterPainter old) => false;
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
        Paint()..color = const Color(0xFF7A6152));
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
          Paint()..color = const Color(0xFF6E8B86));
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
          Paint()..color = Colors.white);
    }
  }

  hill(95 * scale, const Color(0xFFDCE4EE), 36 * scale);
  tree(w * 0.1, h - 62 * scale, 95 * scale);
  tree(w * 0.23, h - 72 * scale, 65 * scale);
  tree(w * 0.82, h - 58 * scale, 105 * scale);
  tree(w * 0.94, h - 70 * scale, 70 * scale);
  hill(55 * scale, Colors.white, 22 * scale);
}
