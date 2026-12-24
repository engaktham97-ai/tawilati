import 'package:flutter/material.dart';

import '../empty_state.dart';
import '../repository.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';

class FavoritesScreen extends StatefulWidget {
  final Repository repo;
  final VoidCallback onExplore;
  const FavoritesScreen(
      {super.key, required this.repo, required this.onExplore});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String query = '';
  String? type;

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final all = repo.favorites.where((v) => v.active).toList();
    if (all.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.favorite,
            title: 'لا توجد مفضلات حتى الآن',
            text: 'أضف المطاعم والكافيهات إلى مفضلتك لتجدها هنا بسهولة',
            button: 'استكشف المطاعم',
            onPressed: widget.onExplore,
          ),
        ),
      );
    }
    final list = all
        .where((v) => type == null || v.type == type)
        .where((v) => v.name.contains(query.trim()))
        .toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
      children: [
        TextField(
          decoration: InputDecoration(
            filled: true,
            fillColor: cardColor,
            prefixIcon: const Icon(Icons.search, color: gold),
            hintText: 'ابحث في مفضلتك...',
            suffixIcon: IconButton(
              icon: const Icon(Icons.tune, color: gold),
              onPressed: () => setState(() => type = null),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 12),
        CategoryPills(
          selected: type,
          counts: {
            null: all.length,
            for (final t in Repository.types)
              t: all.where((v) => v.type == t).length,
          },
          onSelected: (t) => setState(() => type = t),
        ),
        const SizedBox(height: 14),
        if (list.isEmpty) const Center(child: Text('لا توجد نتائج')),
        for (final (i, v) in list.indexed)
          FadeSlideIn(
              key: ValueKey('fav-${v.name}'),
              index: i,
              child: RowVenueCard(repo: repo, venue: v)),
      ],
    );
  }
}
