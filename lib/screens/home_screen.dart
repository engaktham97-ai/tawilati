import 'package:flutter/material.dart';

import '../anim.dart';
import '../models.dart';
import '../repository.dart';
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
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(width: 4, height: 20, color: gold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            TextButton(onPressed: onAll, child: const Text('عرض الكل')),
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
                SizedBox(height: 90, child: Picture(venue.name)),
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

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final now = DateTime.now().hour;
    final active = repo.venues.where((v) => v.active).toList();
    final open = active
        .where((v) => repo.isOpenAt(v, now))
        .where((v) => type == null || v.type == type)
        .toList();
    return RefreshCup(
      onRefresh: repo.refresh,
      children: [
        Greeting(repo.user?.name ?? 'ضيف'),
        if (repo.problem != null)
          Text(repo.problem!, style: const TextStyle(color: gold)),
        header('مفتوح الآن', () => showAll('مفتوح الآن', true)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in categories.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    avatar: Icon(c.value.$2, size: 18, color: gold),
                    showCheckmark: false,
                    label: Text(c.value.$1),
                    selected: type == c.key,
                    selectedColor: brand,
                    onSelected: (on) =>
                        setState(() => type = on ? c.key : null),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: open.isEmpty
              ? Container(
                  key: ValueKey('empty-$type'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: cardBox(),
                  child: const Column(
                    children: [
                      Icon(Icons.storefront, size: 40, color: gold),
                      SizedBox(height: 8),
                      Text('لا يوجد مكان مفتوح الآن'),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  key: ValueKey(type),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [for (final v in open) openCard(v)],
                  ),
                ),
        ),
        const SizedBox(height: 16),
        WheelBanner(repo: repo),
        const SizedBox(height: 8),
        header('جميع الأماكن', () => showAll('جميع الأماكن', false)),
        for (final (i, v) in active.indexed)
          FadeSlideIn(index: i, child: VenueCard(repo: repo, venue: v)),
      ],
    );
  }
}
