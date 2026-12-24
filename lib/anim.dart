import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

/// ثلج هادئ يتساقط خلف المحتوى.
class SnowBackground extends StatefulWidget {
  final Widget child;
  const SnowBackground({super.key, required this.child});

  @override
  State<SnowBackground> createState() => _SnowBackgroundState();
}

class _SnowBackgroundState extends State<SnowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        // ليلة شتوية بأضوية بعيدة
        decoration: const BoxDecoration(
          color: Color(0xFF0B0E14),
          image: DecorationImage(
              image: AssetImage('assets/night.jpg'), fit: BoxFit.cover),
        ),
        child: CustomPaint(
            painter: _SnowPainter(controller), child: widget.child),
      );
}

class _SnowPainter extends CustomPainter {
  final Animation<double> t;
  _SnowPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 90; i++) {
      final radius = 1.2 + random.nextDouble() * 3;
      // الحبة الكبيرة أسرع، وعدد صحيح من الدورات حتى لا تقفز
      final laps = radius > 2.7 ? 2 : 1;
      final p = (random.nextDouble() + t.value * laps) % 1;
      final x = random.nextDouble() * size.width +
          14 * math.sin(2 * math.pi * (t.value * 2 + i / 9));
      paint.color = const Color(0xFFF3E3BC).withAlpha(90 + random.nextInt(120));
      paint.maskFilter =
          MaskFilter.blur(BlurStyle.normal, radius > 3 ? radius * 0.8 : 0.7);
      canvas.drawCircle(Offset(x, p * (size.height + 20) - 10), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => false;
}

/// قصاصات ملوّنة تنزل مرة واحدة.
class Confetti extends StatelessWidget {
  const Confetti({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2600),
          builder: (_, t, __) =>
              CustomPaint(painter: _ConfettiPainter(t), child: const SizedBox.expand()),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  _ConfettiPainter(this.t);

  static const colors = [
    Color(0xFFE08E79),
    Color(0xFF9DBF9E),
    Color(0xFFE9C46A),
    Color(0xFF8FA9C9),
    Color(0xFFC79BC0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final random = math.Random(3);
    for (var i = 0; i < 80; i++) {
      final x = random.nextDouble() * size.width;
      final start = -random.nextDouble() * size.height * 0.5;
      final y = start + t * size.height * (0.9 + random.nextDouble() * 0.6);
      canvas.save();
      canvas.translate(x + 18 * math.sin(t * 8 + i), y);
      canvas.rotate(t * 10 + i);
      canvas.drawRect(
          const Rect.fromLTWH(-4, -2, 8, 5),
          Paint()
            ..color = colors[i % colors.length]
                .withAlpha((255 * (1 - t * t)).round()));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// سحب للأسفل: الفنجان يتعبّى، وعند الإفلات يتم التحديث.
class RefreshCup extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final List<Widget> children;
  const RefreshCup(
      {super.key, required this.onRefresh, required this.children});

  @override
  State<RefreshCup> createState() => _RefreshCupState();
}

class _RefreshCupState extends State<RefreshCup> {
  double pull = 0;
  bool busy = false;

  Future<void> refresh() async {
    setState(() => busy = true);
    await widget.onRefresh();
    if (mounted) {
      setState(() {
        busy = false;
        pull = 0;
      });
    }
  }

  bool onScroll(ScrollNotification n) {
    if (busy || n.depth != 0) return false;
    if (n is ScrollUpdateNotification && n.dragDetails == null && pull >= 90) {
      refresh();
    } else {
      final next = math.max(0.0, -n.metrics.pixels);
      if (next != pull) setState(() => pull = next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: onScroll,
            child: ListView(
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
              children: widget.children,
            ),
          ),
          if (busy || pull > 15)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: busy
                    ? const CoffeeLoader(size: 60)
                    : Center(
                        child: CustomPaint(
                          size: const Size.square(60),
                          painter: CupPainter(math.min(1, pull / 90), 0),
                        ),
                      ),
              ),
            ),
        ],
      );
}

/// جرس يهتز أعلى الشاشة عند وصول طلب.
void ringBell(BuildContext context) {
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      top: 70,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 2200),
            onEnd: () => entry.remove(),
            builder: (_, t, child) => Transform.rotate(
              angle: 0.5 * (1 - t) * math.sin(t * math.pi * 14),
              alignment: Alignment.topCenter,
              child: child,
            ),
            child: const CircleAvatar(
              radius: 38,
              backgroundColor: brand,
              child: Icon(Icons.notifications_active, size: 44, color: gold),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
}

/// المبلغ يعدّ حتى القيمة الجديدة.
class AnimatedMoney extends StatelessWidget {
  final String prefix;
  final int value;
  const AnimatedMoney(this.prefix, this.value, {super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.toDouble()),
        duration: const Duration(milliseconds: 500),
        builder: (_, v, __) => Text('$prefix${money(v.round())}'),
      );
}

/// ترحيب بشمس أو قمر حسب الساعة.
class Greeting extends StatelessWidget {
  final String name;
  const Greeting(this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final morning = hour >= 5 && hour < 12;
    final day = hour >= 5 && hour < 18;
    return Row(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.elasticOut,
          builder: (_, t, child) => Transform.rotate(
              angle: (1 - t) * math.pi,
              child: Transform.scale(scale: t, child: child)),
          child: Icon(day ? Icons.wb_sunny : Icons.nightlight_round,
              color: day ? const Color(0xFFD99A2B) : const Color(0xFF6F7BA6)),
        ),
        const SizedBox(width: 8),
        Text('${morning ? 'صباح الخير' : 'مساء الخير'} $name',
            style: const TextStyle(color: muted)),
      ],
    );
  }
}

/// يد تشرح طريقة الاستعمال أول مرة فقط.
class FirstHint extends StatefulWidget {
  final String id;
  final String text;
  const FirstHint({super.key, required this.id, required this.text});

  @override
  State<FirstHint> createState() => _FirstHintState();
}

class _FirstHintState extends State<FirstHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800))
    ..repeat(reverse: true);
  bool show = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final store = await SharedPreferences.getInstance();
      if (!(store.getBool(widget.id) ?? false) && mounted) {
        setState(() => show = true);
      }
    } catch (_) {}
  }

  Future<void> close() async {
    setState(() => show = false);
    try {
      final store = await SharedPreferences.getInstance();
      await store.setBool(widget.id, true);
    } catch (_) {}
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    return GestureDetector(
      onTap: close,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: cardBox(),
        child: Row(
          children: [
            SlideTransition(
              position: Tween(begin: Offset.zero, end: const Offset(0, 0.3))
                  .animate(controller),
              child: const Icon(Icons.touch_app, color: gold, size: 32),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.text)),
            const Icon(Icons.close, color: muted, size: 18),
          ],
        ),
      ),
    );
  }
}

/// أيقونة تقفز عند اختيارها.
class BounceIcon extends StatelessWidget {
  final IconData icon;
  final bool on;
  const BounceIcon(this.icon, {super.key, required this.on});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(on),
        tween: Tween(begin: on ? 0.5 : 1, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Icon(icon, color: on ? gold : muted),
      );
}

/// هزة خفيفة كلما تغيّر [trigger].
class Shake extends StatelessWidget {
  final int trigger;
  final Widget child;
  const Shake({super.key, required this.trigger, required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(trigger),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        builder: (_, t, child) => Transform.translate(
          offset: Offset(
              trigger == 0 ? 0 : 10 * (1 - t) * math.sin(t * math.pi * 6), 0),
          child: child,
        ),
        child: child,
      );
}

/// موتور التوصيل على خط سير الطلب.
class Rider extends StatefulWidget {
  final bool moving;
  const Rider({super.key, required this.moving});

  @override
  State<Rider> createState() => _RiderState();
}

class _RiderState extends State<Rider> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 350));

  @override
  void initState() {
    super.initState();
    if (widget.moving) controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Rider old) {
    super.didUpdateWidget(old);
    if (widget.moving) {
      if (!controller.isAnimating) controller.repeat(reverse: true);
    } else {
      controller.stop();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, child) => Transform.translate(
            offset: Offset(0, -3 * controller.value), child: child),
        child: Transform.flip(
          flipX: true,
          child: const Icon(Icons.two_wheeler, color: gold, size: 30),
        ),
      );
}

/// انتقال ناعم بين الصفحات: ظهور مع انزلاق وتكبير خفيف.
class SoftTransition extends PageTransitionsBuilder {
  const SoftTransition();

  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    final curve =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(curve),
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(curve),
          child: child,
        ),
      ),
    );
  }
}
