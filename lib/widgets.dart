import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'anim.dart';
import 'appearance.dart';
import 'models.dart';
import 'theme.dart';

/// فنجان قهوة: يتعبّى حسب [fill] ويطلع منه بخار حسب [t].
class CupPainter extends CustomPainter {
  final double fill;
  final double t;
  CupPainter(this.fill, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final line = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round;
    final cup = Path()
      ..moveTo(w * 0.2, h * 0.45)
      ..lineTo(w * 0.72, h * 0.45)
      ..lineTo(w * 0.66, h * 0.88)
      ..lineTo(w * 0.26, h * 0.88)
      ..close();
    canvas.save();
    canvas.clipPath(cup);
    canvas.drawRect(Rect.fromLTRB(0, h * (0.88 - 0.4 * fill), w, h),
        Paint()..color = brand);
    canvas.restore();
    canvas.drawPath(cup, line);
    canvas.drawArc(Rect.fromLTWH(w * 0.62, h * 0.52, w * 0.22, h * 0.2),
        -math.pi / 2, math.pi, false, line);
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1;
      final x = w * (0.32 + 0.14 * i);
      final y = h * (0.38 - 0.2 * phase);
      final steam = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + w * 0.07, y - h * 0.06, x, y - h * 0.11);
      canvas.drawPath(
          steam,
          Paint()
            ..color = fg.withAlpha((180 * math.sin(math.pi * phase)).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.025
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(CupPainter old) => old.fill != fill || old.t != t;
}

class CoffeeLoader extends StatefulWidget {
  final double size;
  const CoffeeLoader({super.key, this.size = 90});

  @override
  State<CoffeeLoader> createState() => _CoffeeLoaderState();
}

class _CoffeeLoaderState extends State<CoffeeLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => CustomPaint(
            size: Size.square(widget.size),
            painter: CupPainter(controller.value, controller.value),
          ),
        ),
      );
}

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 2200), widget.onDone);
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CoffeeCup(size: 240),
            SizedBox(height: 16),
            Center(
              child: Text('Booking Advisor',
                  style: TextStyle(fontSize: 26, color: Color(0xFFC3DDF2))),
            ),
          ],
        ),
      );
}

/// علامة صح ترتسم بالتدريج.
class CheckMark extends StatelessWidget {
  const CheckMark({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          builder: (_, value, __) => CustomPaint(
            size: const Size.square(72),
            painter: _CheckPainter(value),
          ),
        ),
      );
}

class _CheckPainter extends CustomPainter {
  final double t;
  _CheckPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Offset.zero & size, -math.pi / 2,
        2 * math.pi * math.min(1, t * 1.6), false, paint);
    final check = Path()
      ..moveTo(s * 0.27, s * 0.52)
      ..lineTo(s * 0.44, s * 0.68)
      ..lineTo(s * 0.74, s * 0.36);
    final progress = ((t - 0.4) / 0.6).clamp(0.0, 1.0);
    for (final m in check.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}

/// قلب ينبض عند الحفظ.
class HeartButton extends StatelessWidget {
  final bool on;
  final VoidCallback onPressed;
  const HeartButton({super.key, required this.on, required this.onPressed});

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.elasticOut,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(on ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(on), color: gold),
        ),
      );
}

/// صورة المكان تنتقل بنعومة بين الشاشتين.
Widget heroPicture(String name) => Hero(
      tag: 'picture-$name',
      child: Material(type: MaterialType.transparency, child: Picture(name)),
    );

/// فنجان صغير يطير من زر الإضافة إلى زر الطلب.
void flyToCart(BuildContext context) {
  final overlay = Overlay.of(context);
  final box = context.findRenderObject() as RenderBox;
  final start = box.localToGlobal(box.size.center(Offset.zero));
  final screen = MediaQuery.of(context).size;
  final end = Offset(screen.width / 2, screen.height - 100);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInCubic,
      onEnd: () => entry.remove(),
      builder: (_, t, child) {
        final p = Offset.lerp(start, end, t)!;
        return Positioned(
          left: p.dx - 12,
          top: p.dy - 12 - 90 * math.sin(math.pi * t),
          child: child!,
        );
      },
      child: const IgnorePointer(child: Icon(Icons.local_cafe, color: gold)),
    ),
  );
  overlay.insert(entry);
}

/// رسمة الصالة: الطاولات المتاحة ملوّنة والباقي رمادي.
class TableMap extends StatelessWidget {
  final List<TableSpot> tables;
  final List<TableSpot> free;
  final TableSpot? selected;
  final ValueChanged<TableSpot>? onPick;
  const TableMap({
    super.key,
    required this.tables,
    required this.free,
    this.selected,
    this.onPick,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: cardBox(),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [for (final t in tables) table(t)],
        ),
      );

  Widget table(TableSpot t) {
    final available = free.contains(t);
    final chosen = selected == t;
    final color = !available
        ? Colors.grey.shade400
        : chosen
            ? gold
            : brand;
    return GestureDetector(
      onTap: available && onPick != null ? () => onPick!(t) : null,
      child: AnimatedScale(
        scale: chosen ? 1.15 : 1,
        duration: const Duration(milliseconds: 250),
        child: SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < t.seats; i++)
                Align(
                  alignment: Alignment(
                    math.cos(2 * math.pi * i / t.seats - math.pi / 2),
                    math.sin(2 * math.pi * i / t.seats - math.pi / 2),
                  ),
                  // الكراسي تنط عند اختيار الطاولة
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(chosen),
                    tween: Tween(begin: 0, end: chosen ? 1 : 0),
                    duration: Duration(milliseconds: 500 + i * 60),
                    builder: (_, v, child) => Transform.translate(
                      offset: Offset(0, -9 * math.sin(math.pi * v).abs()),
                      child: child,
                    ),
                    child: CircleAvatar(radius: 7, backgroundColor: color),
                  ),
                ),
              CircleAvatar(
                radius: 23,
                backgroundColor: color,
                child: Text('${t.number}',
                    style: TextStyle(color: chosen ? bg : fg)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// خط سير طلب التوصيل.
class OrderTimeline extends StatelessWidget {
  final BookingStatus status;
  const OrderTimeline(this.status, {super.key});

  static const steps = ['استلمنا', 'عم نحضّر', 'بالطريق', 'وصل'];

  @override
  Widget build(BuildContext context) {
    final step = status == BookingStatus.pending
        ? 0
        : status == BookingStatus.confirmed
            ? 1
            : status == BookingStatus.onTheWay
                ? 2
                : 3;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 36,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: step / (steps.length - 1)),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeInOut,
              builder: (_, value, __) => Align(
                alignment: AlignmentDirectional(value * 2 - 1, 0),
                child: Rider(moving: status == BookingStatus.onTheWay),
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (step + 1) / steps.length),
            duration: const Duration(milliseconds: 900),
            builder: (_, value, __) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: gold,
              backgroundColor: line,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++)
                Expanded(
                  child: Text(steps[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11, color: i <= step ? gold : muted)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// بطاقة الولاء: فنجان لكل طلب واصل.
class LoyaltyCard extends StatelessWidget {
  final int orders;
  const LoyaltyCard(this.orders, {super.key});

  @override
  Widget build(BuildContext context) {
    final filled = orders == 0 ? 0 : (orders - 1) % 10 + 1;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardBox(),
      child: Column(
        children: [
          const Text('بطاقة الولاء',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < 10; i++)
                Icon(Icons.local_cafe, color: i < filled ? gold : line),
            ],
          ),
          const SizedBox(height: 8),
          Text('$filled من 10 طلبات · الهدية تجريبية لحد ما يوافق الكافيه',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    );
  }
}

/// «ما بتعرف شو تطلب؟»: يقلّب الأصناف ثم يقف على واحد.
class SurpriseDialog extends StatefulWidget {
  final List<MenuItem> items;
  const SurpriseDialog(this.items, {super.key});

  @override
  State<SurpriseDialog> createState() => _SurpriseDialogState();
}

class _SurpriseDialogState extends State<SurpriseDialog> {
  final random = math.Random();
  late MenuItem item = pick();
  Timer? timer;
  int left = 0;

  MenuItem pick() => widget.items[random.nextInt(widget.items.length)];

  void spin() {
    timer?.cancel();
    left = 14;
    timer = Timer.periodic(const Duration(milliseconds: 110), (t) {
      setState(() {
        item = pick();
        left--;
      });
      if (left <= 0) t.cancel();
    });
  }

  @override
  void initState() {
    super.initState();
    spin();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: bg2,
        title: const Text('شو رأيك بـ...', textAlign: TextAlign.center),
        content: AnimatedSwitcher(
          duration: const Duration(milliseconds: 100),
          child: Text(item.name,
              key: ValueKey(item.name),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, color: gold)),
        ),
        actions: [
          TextButton(onPressed: spin, child: const Text('غيره')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('تمام')),
        ],
      );
}

/// يظهر العنصر صاعداً بعد الذي قبله.
class FadeSlideIn extends StatelessWidget {
  final int index;
  final Widget child;
  const FadeSlideIn({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final delay = math.min(index, 8) * 110;
    final total = delay + 450;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 36 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// خلفية هادئة تطفو فيها حبات قهوة، وفوقها المحتوى.
class FloatingBackground extends StatefulWidget {
  final List<Color> colors;
  final Widget child;
  const FloatingBackground(
      {super.key, required this.colors, required this.child});

  @override
  State<FloatingBackground> createState() => _FloatingBackgroundState();
}

class _FloatingBackgroundState extends State<FloatingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: widget.colors),
        ),
        child: CustomPaint(
          painter: _BeansPainter(controller),
          child: widget.child,
        ),
      );
}

class _BeansPainter extends CustomPainter {
  final Animation<double> t;
  _BeansPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final bean = Paint()..color = const Color(0x263A6D99);
    final crease = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 12; i++) {
      final p = (t.value + i * 0.083) % 1;
      final x = size.width * ((i * 0.37) % 1) +
          18 * math.sin(2 * math.pi * (p + i / 12));
      final y = size.height * (1.05 - p * 1.1);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(2 * math.pi * p + i);
      final rect = Rect.fromCenter(center: Offset.zero, width: 18, height: 26);
      canvas.drawOval(rect, bean);
      canvas.drawArc(rect.deflate(5), -math.pi / 2, math.pi, false, crease);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BeansPainter old) => false;
}

/// فنجان القهوة المتحرك على خلفيته السوداء.
class CoffeeCup extends StatelessWidget {
  final double size;
  const CoffeeCup({super.key, this.size = 180});

  @override
  Widget build(BuildContext context) => Center(
        child: KeepColors(
          child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Container(
            color: Colors.black,
            child: Image.asset('assets/cup.gif',
                width: size * 1.4, fit: BoxFit.contain),
          ),
        ),
        ),
      );
}

/// صورة المقهى (assets/cafe.jpg) تتحرك بهدوء، أو الفنجان إن لم توجد.
class CafeHero extends StatefulWidget {
  const CafeHero({super.key});

  @override
  State<CafeHero> createState() => _CafeHeroState();
}

class _CafeHeroState extends State<CafeHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 10))
        ..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/cafe.jpg',
        errorBuilder: (_, __, ___) => const CoffeeCup(size: 220),
        frameBuilder: (_, image, frame, __) => ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: ScaleTransition(
              scale: Tween(begin: 1.0, end: 1.15).animate(controller),
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: image,
              ),
            ),
          ),
        ),
      );
}
