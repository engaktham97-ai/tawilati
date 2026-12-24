import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../anim.dart';
import '../appearance.dart';
import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'home_screen.dart';

class SearchScreen extends StatefulWidget {
  final Repository repo;
  const SearchScreen({super.key, required this.repo});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final text = TextEditingController();
  String? type;
  String? wish; // اقتراح مختار
  bool near = false;
  List<String> recent = [];

  static const wishes = [
    'جلسات خارجية',
    'جلسات عائلية',
    'عنده توصيل',
    'هدية مع الحجز',
    'مفتوح هلق',
  ];

  static const occasions = [
    ('جلسات عائلية', Icons.family_restroom),
    ('رومانسي', Icons.favorite),
    ('هدية مع الحجز', Icons.card_giftcard),
  ];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final store = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => recent = store.getStringList('recent') ?? []);
    }
  }

  Future<void> remember(String value) async {
    final v = value.trim();
    if (v.isEmpty) return;
    setState(() => recent = [v, ...recent.where((r) => r != v)].take(3).toList());
    final store = await SharedPreferences.getInstance();
    await store.setStringList('recent', recent);
  }

  Future<void> forget() async {
    setState(() => recent = []);
    final store = await SharedPreferences.getInstance();
    await store.remove('recent');
  }

  bool matches(Venue v) {
    final repo = widget.repo;
    return switch (wish) {
      'جلسات خارجية' => v.tables.any((t) => t.place == 'خارجي'),
      'جلسات عائلية' => v.tables.any((t) => t.seats >= 6),
      'عنده توصيل' => v.deliveryFees.isNotEmpty,
      'هدية مع الحجز' => repo.giftsOn(v),
      'مفتوح هلق' => repo.isOpenAt(v, DateTime.now().hour),
      'رومانسي' => v.tables.any((t) => t.seats == 2),
      _ => true,
    };
  }

  void filters() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: bg2,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('فلترة', style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 14),
              CategoryPills(
                selected: type,
                onSelected: (t) {
                  setState(() => type = t);
                  Navigator.of(sheet).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final query = text.text.trim();
    final list = repo.nearest(repo.venues
        .where((v) => v.active)
        .where((v) => type == null || v.type == type)
        .where(matches)
        .where((v) =>
            v.name.contains(query) ||
            repo.menuOf(v).any((i) => i.name.contains(query))));
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color));
    if (near) {
      list.removeWhere((v) => (repo.distanceKm(v) ?? 999) > searchRadius.value);
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: text,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: cardColor,
                  prefixIcon: const Icon(Icons.search, color: gold),
                  hintText: 'ابحث عن مطاعم، كافيهات...',
                  suffixIcon: Padding(
                    padding: const EdgeInsets.all(6),
                    child: GoldChip(
                        label: '✨ بحث ذكي',
                        onTap: () {
                          remember(text.text);
                          setState(() => wish = 'مفتوح هلق');
                        }),
                  ),
                  enabledBorder: border(line),
                  focusedBorder: border(gold),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: remember,
              ),
            ),
            const SizedBox(width: 10),
            SquareButton(icon: Icons.tune, onTap: filters),
          ],
        ),
        const SizedBox(height: 12),
        CategoryPills(
          selected: type,
          onSelected: (t) => setState(() => type = t),
          extra: [
            ('قريب مني', Icons.location_on, near,
                () => setState(() => near = !near)),
            ('حسب المناسبة', Icons.star, wish != null,
                () => setState(() => wish = null)),
          ],
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text('عمليات البحث الأخيرة',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              TextButton(onPressed: forget, child: const Text('مسح الكل')),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final r in recent)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      avatar:
                          const Icon(Icons.history, size: 18, color: gold),
                      label: Text(r),
                      onPressed: () => setState(() => text.text = r),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('اكتشف حسب المناسبة',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (key, icon) in occasions)
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      setState(() => wish = wish == key ? null : key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: wish == key ? gold : line,
                          width: wish == key ? 2 : 1),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Icon(icon, color: gold, size: 30),
                        const SizedBox(height: 6),
                        Text(key,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('أماكن مقترحة وقريبة منك',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (list.isEmpty) const Center(child: Text('لا توجد نتائج')),
        for (final (i, v) in list.indexed)
          FadeSlideIn(
            key: ValueKey('search-${v.name}-$type-$wish'),
            index: i,
            child: RowVenueCard(repo: repo, venue: v),
          ),
      ],
    );
  }
}

String formatDay(DateTime t) => '${t.day}/${t.month}';
