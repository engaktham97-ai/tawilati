import 'package:flutter/material.dart';

import 'theme.dart';

/// مربعات لامعة أثناء التحميل.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(-3 + 6 * controller.value, 0),
            end: Alignment(-1 + 6 * controller.value, 0),
            colors: const [line, Color(0xFF524A38), line],
          ).createShader(rect),
          child: child,
        ),
        child: Column(
          children: [
            for (final h in const [100.0, 240.0, 180.0])
              Container(
                height: h,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: line, borderRadius: BorderRadius.circular(22)),
              ),
          ],
        ),
      );
}
