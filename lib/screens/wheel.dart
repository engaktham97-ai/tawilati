import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../anim.dart';
import '../theme.dart';
import 'home_screen.dart';

const _sliceColors = [Color(0xFFE9C6A6), Color(0xFFFFF4EA), Color(0xFFC9D8C5)];

class _WheelPainter extends CustomPainter {
  final List<String> names; // فارغة للرسم المصغّر
  final int slices;
  _WheelPainter(this.names, this.slices);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final sweep = 2 * math.pi / slices;
    for (var i = 0; i < slices; i++) {
      // القطعة رقم صفر متمركزة أعلى الدولاب
      final start = -math.pi / 2 - sweep / 2 + i * sweep;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start,
          sweep, true, Paint()..color = _sliceColors[i % 3]);
      if (names.isEmpty) continue;
      final label = TextPainter(
        text: TextSpan(
            text: names[i % names.length],
            style: const TextStyle(color: fg, fontSize: 11)),
        textDirection: TextDirection.rtl,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: radius * 0.62);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(start + sweep / 2);
      label.paint(canvas, Offset(radius * 0.28, -label.height / 2));
      canvas.restore();
    }
    final rim = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawCircle(center, radius, rim);
    canvas.drawCircle(center, radius * 0.14, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

/// بطاقة «دولاب الحظ» في الصفحة الرئيسية.
class WheelBanner extends StatefulWidget {
  final Repository repo;
  const WheelBanner({super.key, required this.repo});

  @override
  State<WheelBanner> createState() => _WheelBannerState();
}

class _WheelBannerState extends State<WheelBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void open() => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WheelScreen(repo: widget.repo)));

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
                colors: [Color(0xFFF6D9C3), Color(0xFFF1E7F0)]),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('دولاب الحظ',
                        style: Theme.of(context).textTheme.titleLarge),
                    const Text('وين بدك تسهر؟'),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: open,
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          minimumSize: const Size(0, 40)),
                      icon: const Icon(Icons.casino),
                      label: const Text('لف الدولاب'),
                    ),
                  ],
                ),
              ),
              RotationTransition(
                turns: controller,
                child: CustomPaint(
                    size: const Size.square(110),
                    painter: _WheelPainter(const [], 12)),
              ),
            ],
          ),
        ),
      );
}

class WheelScreen extends StatefulWidget {
  final Repository repo;
  const WheelScreen({super.key, required this.repo});

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen> {
  final random = math.Random();
  late final List<Venue> venues =
      widget.repo.venues.where((v) => v.active).toList();
  // ست قطع على الأقل حتى يبقى شكله دولاباً
  late final int slices = venues.isEmpty
      ? 6
      : venues.length * math.max(1, (6 / venues.length).ceil());
  double turns = 0;
  Venue? picked;
  Venue? next;

  void spin() {
    if (venues.isEmpty || next != null) return;
    final slice = random.nextInt(slices);
    setState(() {
      picked = null;
      next = venues[slice % venues.length];
      turns = turns.floorToDouble() + 6 - slice / slices;
    });
  }

  @override
  Widget build(BuildContext context) {
    final winner = picked;
    return Scaffold(
      appBar: AppBar(title: const Text('وين بدك تسهر؟'), backgroundColor: bg),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.arrow_drop_down, size: 56, color: gold),
          Center(
            child: AnimatedRotation(
              turns: turns,
              duration: const Duration(milliseconds: 3800),
              curve: Curves.easeOutQuart,
              onEnd: () => setState(() {
                picked = next;
                next = null;
              }),
              child: CustomPaint(
                size: const Size.square(280),
                painter: _WheelPainter(
                    [for (final v in venues) v.name], slices),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: next == null ? spin : null,
            icon: const Icon(Icons.casino),
            label: Text(next == null ? 'لف الدولاب' : 'عم يلف...'),
          ),
          if (venues.length == 1)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('لسا في مكان واحد بس، ضيف أماكن ليصير أحلى',
                  textAlign: TextAlign.center, style: TextStyle(color: muted)),
            ),
          if (winner != null) ...[
            const SizedBox(height: 20),
            const SizedBox(height: 160, child: Confetti()),
            Text(winner.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => openVenue(context, widget.repo, winner),
              icon: const Icon(Icons.storefront, color: gold),
              label: const Text('روح عالمكان'),
            ),
          ],
        ],
      ),
    );
  }
}
