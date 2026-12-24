import 'package:flutter/material.dart';

import 'models.dart';
import 'repository.dart';
import 'screens/home_screen.dart';
import 'screens/venue_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// تاج صغير جنب اسم التطبيق.
class Crown extends StatelessWidget {
  final double size;
  const Crown({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 0.8), painter: _CrownPainter());
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = gold;
    canvas.drawPath(
        Path()
          ..moveTo(0, h * 0.2)
          ..lineTo(w * 0.27, h * 0.5)
          ..lineTo(w * 0.5, 0)
          ..lineTo(w * 0.73, h * 0.5)
          ..lineTo(w, h * 0.2)
          ..lineTo(w * 0.86, h * 0.75)
          ..lineTo(w * 0.14, h * 0.75)
          ..close(),
        paint);
    canvas.drawRect(Rect.fromLTWH(w * 0.14, h * 0.85, w * 0.72, h * 0.15), paint);
  }

  @override
  bool shouldRepaint(_CrownPainter old) => false;
}

class SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  const SquareButton(
      {super.key, required this.icon, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            child: Icon(icon, color: gold),
          ),
        ),
      );
}

/// الشريط العلوي: التاج واسم التطبيق يمين، الجرس والحساب يسار.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final int waiting;
  final VoidCallback onBell;
  final VoidCallback onAvatar;
  const AppHeader(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.waiting,
      required this.onBell,
      required this.onAvatar});

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: bg,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Crown(),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(title,
                                  style: const TextStyle(
                                      color: gold,
                                      fontSize: 22,
                                      height: 1.2,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ),
                        ],
                      ),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                ),
                SquareButton(
                    icon: Icons.notifications_none,
                    badge: waiting,
                    onTap: onBell),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: onAvatar,
                  child: const Avatar(size: 46),
                ),
              ],
            ),
          ),
        ),
      );
}

class Avatar extends StatelessWidget {
  final double size;
  const Avatar({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: brand,
          border: Border.all(color: gold, width: 2),
          boxShadow: [BoxShadow(color: gold.withAlpha(60), blurRadius: 12)],
        ),
        child: Icon(Icons.person, color: gold, size: size * 0.6),
      );
}

class GoldButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  const GoldButton(
      {super.key, required this.label, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: gold.withAlpha(70), blurRadius: 12)],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: bg, fontWeight: FontWeight.w800)),
                  if (icon != null) ...[
                    const SizedBox(width: 6),
                    Icon(icon, size: 18, color: bg),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

/// بطاقة «احجز طاولتك الآن».
class QuickBanner extends StatelessWidget {
  final VoidCallback onPressed;
  const QuickBanner({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: cardBox(),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: gold.withAlpha(30),
              child: const Icon(Icons.chair, color: gold),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('احجز طاولتك الآن',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('اختر الوقت والطاولة قبل ما تطلع',
                      style: TextStyle(color: muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GoldButton(label: 'حجز سريع', onTap: onPressed),
          ],
        ),
      );
}

/// أزرار التصنيفات: الكل ثم الأنواع، مع العدد إن وُجد.
class CategoryPills extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelected;
  final Map<String?, int>? counts;
  const CategoryPills(
      {super.key,
      required this.selected,
      required this.onSelected,
      this.counts});

  Widget pill(String? key, String label, IconData? icon) {
    final on = selected == key;
    final count = counts == null ? '' : ' (${counts![key] ?? 0})';
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => onSelected(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: on ? brand : cardColor,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: on ? gold : line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: gold),
                const SizedBox(width: 6),
              ],
              Text('$label$count',
                  style: TextStyle(color: on ? gold : fg)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            pill(null, 'الكل', null),
            for (final c in categories.entries)
              pill(c.key, c.value.$1, c.value.$2),
          ],
        ),
      );
}

/// يفتح المكان، ومعه ورقة الحجز على أقرب ساعة فاضية.
void bookVenue(BuildContext context, Repository repo, Venue venue) {
  final free = repo.freeHours(venue);
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => VenueScreen(
          repo: repo,
          venue: venue,
          initialHour: free.isEmpty ? repo.hour : free.first)));
}

/// حالة المكان هلق.
class LiveStatus extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const LiveStatus({super.key, required this.repo, required this.venue});

  @override
  Widget build(BuildContext context) {
    final open = repo.isOpenAt(venue, DateTime.now().hour);
    final ok = open && repo.accepting(venue);
    final crowd = repo.crowd(venue);
    final text = [
      !open
          ? 'مسكّر هلق'
          : !repo.accepting(venue)
              ? 'الحجز موقّف'
              : repo.workingHours(venue) == null
                  ? 'متاح للحجز'
                  : 'مفتوح الآن',
      if (crowd.isNotEmpty) crowd,
    ].join(' · ');
    final color = ok ? const Color(0xFF4CD08A) : const Color(0xFFE57373);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
          color: color.withAlpha(28), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 12))),
        ],
      ),
    );
  }
}

String _where(Repository repo, Venue venue) {
  final km = repo.distanceKm(venue);
  return [
    venue.area,
    venue.type,
    if (km != null) 'يبعد ${km.toStringAsFixed(1)} كم',
  ].where((s) => s.isNotEmpty).join(' · ');
}

/// بطاقة كبيرة: صورة فوق ومعلومات وزر حجز.
class BigVenueCard extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const BigVenueCard({super.key, required this.repo, required this.venue});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: cardBox(),
        child: InkWell(
          onTap: () => openVenue(context, repo, venue),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 170,
                child: Stack(
                  children: [
                    Positioned.fill(child: Picture(venue.name)),
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: bg.withAlpha(215),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: gold.withAlpha(70)),
                        ),
                        child: Text(venue.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(venue.name,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(_where(repo, venue),
                              style: const TextStyle(
                                  color: muted, fontSize: 12)),
                          Text(repo.rating(venue),
                              style:
                                  const TextStyle(color: gold, fontSize: 13)),
                          const SizedBox(height: 4),
                          LiveStatus(repo: repo, venue: venue),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GoldButton(
                        label: 'احجز طاولة',
                        onTap: () => bookVenue(context, repo, venue)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// بطاقة أفقية: معلومات يمين وصورة يسار.
class RowVenueCard extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const RowVenueCard({super.key, required this.repo, required this.venue});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: cardBox(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openVenue(context, repo, venue),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(venue.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(_where(repo, venue),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12)),
                      Text(repo.rating(venue),
                          style: const TextStyle(color: gold, fontSize: 13)),
                      const SizedBox(height: 4),
                      LiveStatus(repo: repo, venue: venue),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: GoldButton(
                                  label: 'احجز الآن',
                                  icon: Icons.north_west,
                                  onTap: () =>
                                      bookVenue(context, repo, venue)),
                            ),
                          ),
                          HeartButton(
                            on: repo.favorites.contains(venue),
                            onPressed: () => repo.toggleFavorite(venue),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(width: 112, height: 126, child: heroPictureFor(venue)),
              ],
            ),
          ),
        ),
      );

  // بدون انتقال Hero: المكان نفسه قد يظهر مرتين بالصفحة
  Widget heroPictureFor(Venue venue) => Picture(venue.name);
}
