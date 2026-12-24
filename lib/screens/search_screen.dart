import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../anim.dart';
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
  List<String> recent = [];

  static const wishes = [
    'جلسات خارجية',
    'جلسات عائلية',
    'عنده توصيل',
    'هدية مع الحجز',
    'مفتوح هلق',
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
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color));

    return ListView(
      padding: const EdgeInsets.all(16),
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
                  hintText: 'ابحث عن مطعم أو كافيه أو متجر...',
                  enabledBorder: border(gold.withAlpha(90)),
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
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: cardBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('اقتراحات لك ✨',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final w in wishes)
                    ChoiceChip(
                      label: Text(w),
                      shape: const StadiumBorder(),
                      showCheckmark: false,
                      selected: wish == w,
                      selectedColor: brand,
                      onSelected: (on) => setState(() => wish = on ? w : null),
                    ),
                ],
              ),
            ],
          ),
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
          for (final r in recent)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionChip(
                avatar: const Icon(Icons.history, size: 18, color: muted),
                label: Text(r),
                onPressed: () => setState(() => text.text = r),
              ),
            ),
        ],
        const SizedBox(height: 16),
        const Text('أماكن مقترحة لك',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
