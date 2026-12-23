import 'package:flutter/material.dart';

import 'theme.dart';

/// الشعار: فنجان عليه حرف B ويطلع منه بخار.
class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 150});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: gold,
          borderRadius: BorderRadius.circular(size * 0.27),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                offset: Offset(0, 8)),
          ],
        ),
        child: CustomPaint(painter: _LogoPainter()),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final white = Paint()..color = Colors.white;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.045;
    canvas.drawPath(
        Path()
          ..moveTo(s * 0.19, s * 0.45)
          ..lineTo(s * 0.71, s * 0.45)
          ..quadraticBezierTo(s * 0.71, s * 0.84, s * 0.45, s * 0.84)
          ..quadraticBezierTo(s * 0.19, s * 0.84, s * 0.19, s * 0.45)
          ..close(),
        white);
    canvas.drawArc(Rect.fromLTWH(s * 0.62, s * 0.5, s * 0.2, s * 0.19),
        -1.57, 3.14, false, stroke);
    for (final x in [0.33, 0.45, 0.57]) {
      canvas.drawPath(
          Path()
            ..moveTo(s * x, s * 0.37)
            ..quadraticBezierTo(s * (x + 0.06), s * 0.31, s * x, s * 0.26)
            ..quadraticBezierTo(s * (x - 0.04), s * 0.22, s * x, s * 0.18),
          stroke..strokeWidth = s * 0.028);
    }
    final b = TextPainter(
      text: TextSpan(
          text: 'B',
          style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: s * 0.3,
              height: 1,
              fontWeight: FontWeight.w900,
              color: gold)),
      textDirection: TextDirection.ltr,
    )..layout();
    b.paint(canvas, Offset(s * 0.45 - b.width / 2, s * 0.62 - b.height / 2));
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
