import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../anim.dart';
import '../theme.dart';
import 'home_screen.dart';

const _sliceColors = [Color(0xFFC3DDF2), Color(0xFFF4F9FE), Color(0xFFD8D9F0)];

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
            style: const TextStyle(
                fontFamily: 'Tajawal', color: fg, fontSize: 11)),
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

/// أشعة خلف الدولاب.
class _Rays extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.08, size.height * 0.57);
    final rect = Rect.fromCircle(center: center, radius: size.width * 1.2);
    final paint = Paint()..color = const Color(0x14FFFFFF);
    for (var i = 0; i < 12; i++) {
      canvas.drawArc(rect, i * math.pi / 6, math.pi / 12, true, paint);
    }
  }

  @override
  bool shouldRepaint(_Rays old) => false;
}

class _BannerWheel extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final face = Rect.fromCircle(center: center, radius: radius - 12);
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFA9C9E6));
    for (var i = 0; i < 12; i++) {
      canvas.drawArc(
          face,
          i * math.pi / 6,
          math.pi / 6,
          true,
          Paint()
            ..color =
                i.isEven ? const Color(0xFF5B8DB8) : const Color(0xFFF4F9FE));
    }
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final p = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 6);
      canvas.drawCircle(p, 6, Paint()..color = const Color(0x66FFFFFF));
      canvas.drawCircle(p, 3, Paint()..color = const Color(0xFFFFFFFF));
    }
    canvas.drawCircle(
        center, radius * 0.19, Paint()..color = const Color(0xFFD9E8F5));
    canvas.drawCircle(
        center, radius * 0.14, Paint()..color = const Color(0xFF3A6D99));
  }

  @override
  bool shouldRepaint(_BannerWheel old) => false;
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
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void open() => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WheelScreen(repo: widget.repo)));

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: open,
        child: Container(
          height: 180,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
                colors: [Color(0xFF4F7FAB), Color(0xFF34587D)]),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x4034587D),
                  blurRadius: 18,
                  offset: Offset(0, 8)),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _Rays())),
              Positioned(
                left: -70,
                top: 2,
                child: RotationTransition(
                  turns: controller,
                  child: CustomPaint(
                      size: const Size.square(205), painter: _BannerWheel()),
                ),
              ),
              const Positioned(
                left: 17,
                top: -10,
                child: Icon(Icons.arrow_drop_down,
                    size: 34, color: Colors.white),
              ),
              Positioned(
                right: 20,
                top: 10,
                bottom: 10,
                left: 135,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('دولاب',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              height: 1.1,
                              fontWeight: FontWeight.bold)),
                      const Text('الحظ',
                          style: TextStyle(
                              color: Color(0xFFE6F4FF),
                              fontSize: 46,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(
                                    color: Color(0x80000000),
                                    offset: Offset(2, 3)),
                              ])),
                      const Text('خلي الدولاب يختارلك وين بدك تسهر',
                          style:
                              TextStyle(color: Colors.white, fontSize: 13)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('لف الدولاب',
                                style: TextStyle(
                                    color: gold,
                                    fontWeight: FontWeight.bold)),
                            SizedBox(width: 10),
                            Icon(Icons.arrow_forward, color: gold, size: 20),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
