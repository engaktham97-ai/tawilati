import 'package:flutter/material.dart';

import '../anim.dart';
import '../models.dart';
import '../repository.dart';
import '../shimmer.dart';
import 'offers_banner.dart';
import '../theme.dart';
import '../widgets.dart';
import 'venue_card.dart';
import 'venue_screen.dart';
import 'wheel.dart';

const categories = {
  'مطعم': ('مطاعم', Icons.restaurant),
  'كافيه': ('كافيهات', Icons.local_cafe),
  'فندق': ('فنادق', Icons.hotel),
  'ملاهي': ('ملاهي', Icons.attractions),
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
                      fontSize: 22, fontWeight: FontWeight.bold)),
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
              padding: const EdgeInsets.all(16),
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

  // بدون صورة متحركة بين الصفحات: نفس المكان يظهر أيضاً في «جميع الأماكن»
  Widget openCard(Venue venue) => Container(
        width: 190,
        margin: const EdgeInsetsDirectional.only(end: 10),
        decoration: cardBox(),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openVenue(context, widget.repo, venue),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: Picture(venue.name)),
                const SizedBox(height: 6),
                Text(venue.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(venue.area,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  Widget circle(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: gold.withAlpha(12)),
      );

  Widget emptyState() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 116,
            height: 116,
            child: Stack(
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: gold.withAlpha(24),
                    child: const Icon(Icons.storefront_outlined,
                        size: 48, color: gold),
                  ),
                ),
                const Positioned(
                  left: 4,
                  bottom: 10,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(0xFFD4A017),
                    child: Icon(Icons.nightlight_round,
                        size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text('لا يوجد مكان مفتوح الآن',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('تحقق لاحقاً، تفتح الأماكن في أوقات مختلفة خلال اليوم',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted)),
        ],
      );

  Widget openPanel(List<Venue> open) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cardColor,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Stack(
          children: [
            Positioned(top: -50, left: -40, child: circle(150)),
            Positioned(bottom: -60, right: -50, child: circle(170)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final c in categories.entries
                          .where((c) => c.key != 'ملاهي'))
                        Expanded(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 3),
                            child: ChoiceChip(
                              showCheckmark: false,
                              shape: const StadiumBorder(),
                              label: Center(
                                child: FittedBox(
                                  child: Row(
                                    children: [
                                      Icon(c.value.$2, size: 16, color: gold),
                                      const SizedBox(width: 4),
                                      Text(c.value.$1),
                                    ],
                                  ),
                                ),
                              ),
                              selected: type == c.key,
                              selectedColor: brand,
                              onSelected: (on) =>
                                  setState(() => type = on ? c.key : null),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 240,
                    width: double.infinity,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: open.isEmpty
                          ? KeyedSubtree(
                              key: ValueKey('empty-$type'),
                              child: emptyState())
                          : ListView(
                              key: ValueKey(type),
                              scrollDirection: Axis.horizontal,
                              children: [for (final v in open) openCard(v)],
                            ),
                    ),
                  ),
                ],
              ),
            ),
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
    return RefreshCup(
      onRefresh: repo.refresh,
      children: [
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        if (repo.loading)
          const Shimmer()
        else
          OffersBanner(repo: repo),
        header('مفتوح الآن', () => showAll('مفتوح الآن', true)),
        openPanel(open),
        const SizedBox(height: 26),
        WheelBanner(repo: repo),
        header('جميع الأماكن', () => showAll('جميع الأماكن', false)),
        for (final (i, v) in active.indexed)
          FadeSlideIn(index: i, child: VenueCard(repo: repo, venue: v)),
      ],
    );
  }
}
