import 'package:flutter/material.dart';

import '../anim.dart';
import '../models.dart';
import '../repository.dart';
import '../shimmer.dart';
import 'offers_banner.dart';
import '../theme.dart';
import '../widgets.dart';
import '../ui.dart';
import 'quick_book.dart';
import 'venue_card.dart';
import 'venue_screen.dart';
import 'wheel.dart';

const categories = {
  'مطعم': ('مطاعم', Icons.restaurant),
  'كافيه': ('كافيهات', Icons.local_cafe),
  'متجر': ('متاجر', Icons.storefront),
  'فندق': ('فنادق', Icons.hotel),
  'ملاهي': ('ملاهي', Icons.attractions),
  'هدايا': ('متاجر هدايا', Icons.card_giftcard),
};

void openVenue(BuildContext context, Repository repo, Venue venue) =>
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => VenueScreen(repo: repo, venue: venue)));

class HomeScreen extends StatefulWidget {
  final Repository repo;
  const HomeScreen({super.key, required this.repo});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? type;

  Widget header(String title, VoidCallback onAll) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 14),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 28,
              decoration: BoxDecoration(
                  color: gold, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
            ),
            TextButton(
              onPressed: onAll,
              style: TextButton.styleFrom(
                backgroundColor: gold.withAlpha(26),
                shape: StadiumBorder(
                    side: BorderSide(color: gold.withAlpha(50))),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: const Text('عرض الكل',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

  void showAll(String title, bool openOnly) {
    final repo = widget.repo;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title), backgroundColor: bg),
        body: ListenableBuilder(
          listenable: repo,
          builder: (context, _) {
            final now = DateTime.now().hour;
            final list = repo.venues
                .where((v) => v.active)
                .where((v) => !openOnly || repo.isOpenAt(v, now))
                .toList();
            return ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (list.isEmpty) const Center(child: Text('لا توجد أماكن')),
                for (final (i, v) in list.indexed)
                  FadeSlideIn(
                      index: i, child: VenueCard(repo: repo, venue: v)),
              ],
            );
          },
        ),
      ),
    ));
  }

  Widget popularCard(Venue v) => Container(
        width: 290,
        margin: const EdgeInsetsDirectional.only(end: 10),
        decoration: cardBox(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openVenue(context, widget.repo, v),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(width: 72, height: 72, child: Picture(v.name)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${v.type} · ${v.area}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                ),
                Text(widget.repo.rating(v),
                    style: const TextStyle(color: gold, fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  Widget emptyState() => Container(
        padding: const EdgeInsets.all(24),
        decoration: cardBox(),
        child: const Column(
          children: [
            Icon(Icons.nightlight_round, size: 44, color: gold),
            SizedBox(height: 10),
            Text('لا يوجد مكان مفتوح الآن',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('تحقق لاحقاً، تفتح الأماكن في أوقات مختلفة خلال اليوم',
                textAlign: TextAlign.center, style: TextStyle(color: muted)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final now = DateTime.now().hour;
    final active = repo.nearest(repo.venues.where((v) => v.active));
    final open = active
        .where((v) => repo.isOpenAt(v, now))
        .where((v) => type == null || v.type == type)
        .toList();
    // الأكثر طلباً حسب الحجوزات والطلبات المعروفة
    int count(Venue v) => repo.requests.where((r) => r.venue == v).length;
    final popular = [...active]..sort((a, b) => count(b) - count(a));
    return RefreshCup(
      onRefresh: repo.refresh,
      children: [
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        QuickBanner(onPressed: () => quickBook(context, repo)),
        const SizedBox(height: 12),
        if (repo.loading) const Shimmer() else OffersBanner(repo: repo),
        header('مفتوح الآن', () => showAll('مفتوح الآن', true)),
        CategoryPills(
          selected: type,
          onSelected: (t) => setState(() => type = t),
        ),
        const SizedBox(height: 14),
        if (open.isEmpty) emptyState(),
        for (final (i, v) in open.take(2).indexed)
          FadeSlideIn(
              key: ValueKey('open-${v.name}'),
              index: i,
              child: BigVenueCard(repo: repo, venue: v)),
        const SizedBox(height: 12),
        WheelBanner(repo: repo),
        header('الأكثر طلباً ومناسبة', () => showAll('جميع الأماكن', false)),
        SizedBox(
          height: 92,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final v in popular) popularCard(v),
            ],
          ),
        ),
      ],
    );
  }
}
