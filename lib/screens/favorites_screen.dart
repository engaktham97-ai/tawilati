import 'package:flutter/material.dart';

import '../repository.dart';
import '../widgets.dart';
import 'venue_card.dart';

class FavoritesScreen extends StatelessWidget {
  final Repository repo;
  const FavoritesScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    final list = repo.favorites.where((v) => v.active).toList();
    if (list.isEmpty) {
      return const Center(child: Text('اكبس على القلب لتحفظ المكان هون'));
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
