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
  Widget build(BuildContext context) => backdrop.value == 'none'
      ? widget.child
      : Listener(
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
    final kind = mode == 'auto' ? seasonal(now) : mode;

    // وهج ذهبي هادئ بالزاوية
    final glow = Rect.fromCircle(center: Offset(w * 0.1, 0), radius: w * 0.9);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(
              colors: [Color(0x1CE3BC5E), Color(0x00E3BC5E)]).createShader(glow));

    switch (kind) {
      case 'rain' when mode != 'auto':
        rain(canvas, size, v);
      case 'rain':
        falling(canvas, size, v, 'snow');
      case 'steam':
        steam(canvas, size, v);
      case 'lanterns':
        break;
      default:
        falling(canvas, size, v, kind);
    }

    if (mode == 'lanterns') {
      lanterns(canvas, size, v);
    }
  }

  /// ثلج أو ورد أو ورق شجر أو لمعات.
  void falling(Canvas canvas, Size size, double v, String kind) {
    final random = math.Random(11);
    final count = mode == 'auto' ? 16 : (kind == 'snow' ? 80 : 28);
    for (var i = 0; i < count; i++) {
      final r = 1.4 + random.nextDouble() * 2.6;
      final laps = r > 2.8 ? 4 : 3;
      final p = (random.nextDouble() + v * laps) % 1;
      final x = random.nextDouble() * size.width +
          14 * math.sin(2 * math.pi * (v * 6 + i / 9));
      final at = touch.push(Offset(x, p * (size.height + 20) - 10));
      final paint = Paint();
      if (kind == 'snow') {
        // ثلاث طبقات: بعيد صغير وحاد، وقريب كبير ومموّه
        final near = i % 7 == 0;
        canvas.drawCircle(
            at,
            near ? r * 2 : r * 0.8,
            paint
              ..color = Color(near ? 0x55FFFFFF : 0xAAF4F6FF)
              ..maskFilter = MaskFilter.blur(
                  BlurStyle.normal, near ? r : r * 0.35));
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
