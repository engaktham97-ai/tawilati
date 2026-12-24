import 'dart:async';

import 'package:flutter/material.dart';

import '../anim.dart';
import '../logo.dart';
import '../theme.dart';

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
    final name = CurvedAnimation(
        parent: intro, curve: const Interval(0.6, 1, curve: Curves.easeOut));
    return Scaffold(
      body: SnowBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(scale: pop, child: const Logo()),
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
    );
  }
}
