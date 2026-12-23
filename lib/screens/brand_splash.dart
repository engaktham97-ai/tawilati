import 'dart:async';

import 'package:flutter/material.dart';

import '../anim.dart';
import '../theme.dart';
import '../winter.dart';

/// شاشة شتوية: أيقونة التطبيق بحرف B مع قبعة صوف، ثم الاسم.
class BrandSplash extends StatefulWidget {
  final VoidCallback onDone;
  const BrandSplash({super.key, required this.onDone});

  @override
  State<BrandSplash> createState() => _BrandSplashState();
}

class _BrandSplashState extends State<BrandSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..forward();
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 3600), widget.onDone);
  }

  @override
  void dispose() {
    timer.cancel();
    intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pop = CurvedAnimation(
        parent: intro, curve: const Interval(0, 0.55, curve: Curves.elasticOut));
    final hat = CurvedAnimation(
        parent: intro,
        curve: const Interval(0.35, 0.65, curve: Curves.bounceOut));
    final name = CurvedAnimation(
        parent: intro, curve: const Interval(0.6, 1, curve: Curves.easeOut));
    return Scaffold(
      body: SnowBackground(
        colors: const [Color(0xFFC9D6E6), Color(0xFFE9EEF4), Color(0xFFFDFCFB)],
        child: CustomPaint(
          foregroundPainter: _WinterGround(),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: pop,
                  child: SizedBox(
                    width: 190,
                    height: 200,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(
                          width: 150,
                          height: 150,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: gold,
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 18,
                                  offset: Offset(0, 8)),
                            ],
                          ),
                          child: const Text('B',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                  fontSize: 104,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                        ),
                        Positioned(
                          top: 0,
                          child: SlideTransition(
                            position: Tween(
                                    begin: const Offset(0, -2.5),
                                    end: Offset.zero)
                                .animate(hat),
                            child: FadeTransition(
                              opacity: intro,
                              child: CustomPaint(
                                  size: const Size(120, 72),
                                  painter: _Beanie()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedBuilder(
                  animation: name,
                  builder: (_, child) => ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: name.value,
                      child: child,
                    ),
                  ),
                  child: const Text('Booking Advisor',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: gold)),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// قبعة صوف شتوية.
class _Beanie extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wool = Paint()..color = const Color(0xFF5F7A99);
    final dome = Path()
      ..moveTo(w * 0.08, h * 0.78)
      ..quadraticBezierTo(w * 0.1, h * 0.12, w * 0.5, h * 0.16)
      ..quadraticBezierTo(w * 0.9, h * 0.12, w * 0.92, h * 0.78)
      ..close();
    canvas.drawPath(dome, wool);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(0, h * 0.7, w, h),
            const Radius.circular(12)),
        Paint()..color = const Color(0xFF45607E));
    final rib = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 3;
    for (var x = 12.0; x < w - 6; x += 14) {
      canvas.drawLine(Offset(x, h * 0.75), Offset(x, h * 0.95), rib);
    }
    canvas.drawCircle(
        Offset(w / 2, h * 0.14), h * 0.15, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Beanie old) => false;
}

class _WinterGround extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => paintWinterGround(canvas, size, 1);

  @override
  bool shouldRepaint(_WinterGround old) => false;
}
