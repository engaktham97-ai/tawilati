import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

/// اسم التطبيق يُكتب حرفاً حرفاً، ينتظر، ثم يُمسح ويعاد.
class Typewriter extends StatefulWidget {
  final String text;
  const Typewriter(this.text, {super.key});

  @override
  State<Typewriter> createState() => _TypewriterState();
}

class _TypewriterState extends State<Typewriter> {
  static const tick = Duration(milliseconds: 130);
  static const hold = 18; // كم نبضة يبقى الاسم كاملاً
  late final Timer timer;
  int step = 0;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(tick, (_) => setState(() => step++));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final length = widget.text.length;
    // كتابة، ثم انتظار، ثم مسح، ثم وقفة قصيرة
    final i = step % (length * 2 + hold + 4);
    final shown = i <= length
        ? i
        : i <= length + hold
            ? length
            : (length * 2 + hold - i).clamp(0, length);
    return Text.rich(
      TextSpan(
        text: widget.text.substring(0, shown),
        children: [
          TextSpan(
              text: '|',
              style: TextStyle(
                  color: (step ~/ 4).isEven ? gold : Colors.transparent)),
        ],
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: gold),
    );
  }
}
