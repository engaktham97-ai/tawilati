import 'dart:convert';
import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

import 'appearance.dart';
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
  final bool plain; // أيقونة فقط بدون مربع حواليها
  const SquareButton(
      {super.key,
      required this.icon,
      required this.onTap,
      this.badge = 0,
      this.plain = false});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: plain
              ? null
              : BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: neonColor, width: 1.2),
                  boxShadow: neonShadow,
                ),
          child: Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            child: Icon(icon, color: gold, size: plain ? 23 : 19),
          ),
        ),
      );
}

/// رأس الرئيسية: اسم التطبيق بالوسط، وأزرار البحث والفلترة، والجرس والحساب.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final bool home;
  final String title;
  final String place;
  final int waiting;
  final VoidCallback onBell;
  final VoidCallback onAvatar;
  final VoidCallback onSearch;
  final VoidCallback onBack;
  const AppHeader(
      {super.key,
      required this.home,
      required this.title,
      required this.place,
      required this.waiting,
      required this.onBell,
      required this.onAvatar,
      required this.onSearch,
      required this.onBack});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  Widget get bell => SquareButton(
      icon: Icons.notifications_none, badge: waiting, onTap: onBell);

  Widget get avatar => GestureDetector(
      onTap: onAvatar, child: const Avatar(size: 38));

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border(bottom: BorderSide(color: line.withAlpha(110))),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: home ? homeRow() : pageColumn(),
          ),
        ),
      );

  Widget homeRow() => Row(
        children: [
          avatar,
          const SizedBox(width: 10),
          SquareButton(
              icon: Icons.notifications_none,
              badge: waiting,
              onTap: onBell,
              plain: true),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const FittedBox(child: Wordmark()),
                FittedBox(
                  child: Row(
                    children: [
                      const Text('بوكينج أدفايزور ',
                          style: TextStyle(color: gold, fontSize: 11)),
                      const Icon(Icons.location_on, color: gold, size: 13),
                      Text(' $place',
                          style: const TextStyle(color: gold, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SquareButton(icon: Icons.tune, onTap: onSearch, plain: true),
          const SizedBox(width: 10),
          SquareButton(icon: Icons.saved_search, onTap: onSearch, plain: true),
        ],
      );

  Widget pageColumn() => Row(
              children: [
                SquareButton(icon: Icons.arrow_back, onTap: onBack),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 20,
                                    height: 1.3,
                                    fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 8),
                          const Crown(size: 18),
                        ],
                      ),
                      Text(place,
                          style: const TextStyle(color: muted, fontSize: 11)),
                    ],
                  ),
                ),
                bell,
                const SizedBox(width: 10),
                avatar,
              ],
            );
}

/// اسم التطبيق بالخط الذهبي وفوقه تاج.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ShaderMask(
              shaderCallback: (r) => goldGradient.createShader(r),
              child: const Text('Booking Advisor',
                  style: TextStyle(
                      fontFamily: 'Playfair',
                      color: Colors.white,
                      fontSize: 21,
                      height: 1.3,
                      fontVariations: [FontVariation('wght', 700)])),
            ),
            const Positioned(top: -1, right: 30, child: Crown(size: 13)),
          ],
        ),
      );
}

/// صورة صغيرة مع الدور والاسم، لرأس لوحات التحكم.
class NameChip extends StatelessWidget {
  final String role;
  final String name;
  const NameChip({super.key, required this.role, required this.name});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.fromSTEB(3, 3, 9, 3),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: neonColor, width: 1.1),
          boxShadow: neonShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Avatar(size: 28),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 62),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(role,
                      maxLines: 1,
                      style: const TextStyle(color: muted, fontSize: 11)),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// طلب تبديل التبويب من صفحة داخلية.
final ValueNotifier<int?> tabRequest = ValueNotifier(null);

class Avatar extends StatelessWidget {
  final double size;
  const Avatar({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: brand,
          border: Border.all(color: neonColor, width: 1.5),
          boxShadow: neonShadow,
        ),
        child: ValueListenableBuilder<String?>(
          valueListenable: avatar,
          builder: (_, data, __) => data == null
              ? Icon(Icons.person, color: gold, size: size * 0.6)
              : ClipOval(
                  child: KeepColors(
                    child: Image.memory(base64Decode(data),
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        gaplessPlayback: true),
                  ),
                ),
        ),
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
          border: Border.all(color: const Color(0xFFFFE7AE)),
          boxShadow: neonShadow,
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

class GoldChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const GoldChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: brand,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: neonColor),
            boxShadow: neonShadow,
          ),
          child: Text(label,
              style: const TextStyle(color: gold, fontSize: 11)),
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
            GoldButton(
                label: 'حجز سريع',
                icon: Icons.arrow_forward,
                onTap: onPressed),
          ],
        ),
      );
}

/// أزرار التصنيفات: الكل ثم الأنواع، مع العدد إن وُجد.
class CategoryPills extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelected;
  final Map<String?, int>? counts;
  final List<(String, IconData, bool, VoidCallback)> extra;
  const CategoryPills(
      {super.key,
      required this.selected,
      required this.onSelected,
      this.counts,
      this.extra = const []});

  Widget pill(String? key, String label, IconData? icon,
      {bool? active, VoidCallback? tap}) {
    final on = active ?? selected == key;
    final count =
        counts == null || tap != null ? '' : ' (${counts![key] ?? 0})';
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: tap ?? () => onSelected(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            gradient: on ? goldGradient : null,
            color: on ? null : cardColor,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: neonColor.withAlpha(on ? 255 : 170)),
            boxShadow: neonShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: on ? bg : gold),
                const SizedBox(width: 6),
              ],
              Text('$label$count',
                  style: TextStyle(color: on ? bg : fg)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // مساحة للوهج حتى لا ينقص
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            pill(null, 'الكل', null),
            for (final c in categories.entries)
              pill(c.key, c.value.$1, c.value.$2),
            for (final e in extra)
              pill(null, e.$1, e.$2, active: e.$3, tap: e.$4),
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
  final bool mini; // تأخذ عرض نصها فقط
  const LiveStatus(
      {super.key, required this.repo, required this.venue, this.mini = false});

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
      if (ok && repo.freeHours(venue).isNotEmpty) 'طاولة لـ${repo.guests}',
      if (crowd.isNotEmpty) crowd,
    ].join(' · ');
    final color = ok ? success : danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
          color: color.withAlpha(28), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          if (mini)
            Text(text, style: TextStyle(color: color, fontSize: 11))
          else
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

/// بطاقة كبيرة: الصورة تملأ البطاقة والمعلومات فوقها.
class BigVenueCard extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const BigVenueCard({super.key, required this.repo, required this.venue});

  @override
  Widget build(BuildContext context) => Container(
        height: 330,
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: gold.withAlpha(130)),
          boxShadow: [BoxShadow(color: gold.withAlpha(30), blurRadius: 18)],
        ),
        child: InkWell(
          onTap: () => openVenue(context, repo, venue),
          child: Stack(
            children: [
              Positioned.fill(child: Picture(venue.name, big: true)),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.3, 0.68, 1],
                      colors: [
                        Color(0x00000000),
                        Color(0xD9161B25),
                        Color(0xFF161B25)
                      ],
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 12,
                end: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: bg.withAlpha(200),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.coffee, size: 18, color: gold),
                      const SizedBox(width: 6),
                      Text(venue.name,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${venue.name} • ${venue.area.split(' - ').first}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w700)),
                    Text(_where(repo, venue),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 12)),
                    Text(repo.rating(venue),
                        style: const TextStyle(color: gold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        GoldButton(
                            label: 'احجز طاولة',
                            icon: Icons.calendar_month,
                            onTap: () => bookVenue(context, repo, venue)),
                        const Spacer(),
                        LiveStatus(repo: repo, venue: venue, mini: true),
                      ],
                    ),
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
                      GoldButton(
                          label: 'احجز الآن',
                          icon: Icons.arrow_forward,
                          onTap: () => bookVenue(context, repo, venue)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 122,
                  height: 148,
                  child: Stack(
                    children: [
                      Positioned.fill(child: Picture(venue.name)),
                      PositionedDirectional(
                        top: 2,
                        end: 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: bg.withAlpha(180)),
                          child: HeartButton(
                            on: repo.favorites.contains(venue),
                            onPressed: () => repo.toggleFavorite(venue),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
