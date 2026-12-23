import 'package:flutter/material.dart';

import '../empty_state.dart';
import '../repository.dart';
import '../widgets.dart';
import 'venue_card.dart';

class FavoritesScreen extends StatelessWidget {
  final Repository repo;
  final VoidCallback onExplore;
  const FavoritesScreen(
      {super.key, required this.repo, required this.onExplore});

  @override
  Widget build(BuildContext context) {
    final list = repo.favorites.where((v) => v.active).toList();
    if (list.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.favorite,
            title: 'لا توجد مفضلات حتى الآن',
            text: 'أضف المطاعم والكافيهات إلى مفضلتك لتجدها هنا بسهولة',
            button: 'استكشف المطاعم',
            onPressed: onExplore,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (i, v) in list.indexed)
          FadeSlideIn(index: i, child: VenueCard(repo: repo, venue: v)),
      ],
    );
  }
}
