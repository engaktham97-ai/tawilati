import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'venue_screen.dart';

class VenueCard extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const VenueCard({super.key, required this.repo, required this.venue});

  void open(BuildContext context, [int? hour]) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              VenueScreen(repo: repo, venue: venue, initialHour: hour),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final free = repo.freeHours(venue);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: cardBox(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(context),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 140, child: Picture(venue.name)),
              Row(
                children: [
                  Expanded(
                    child: Text(venue.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    onPressed: () => repo.toggleFavorite(venue),
                    icon: Icon(
                        repo.favorites.contains(venue)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: gold),
                  ),
                ],
              ),
              Text('${repo.rating(venue)} · ${venue.type} · ${venue.area}',
                  style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 6),
              if (free.isEmpty)
                const Text('لا توجد أوقات متاحة بهذا اليوم')
              else
                Wrap(
                  spacing: 8,
                  children: [
                    for (final h in free)
                      ActionChip(
                        label: Text('$h:00'),
                        backgroundColor: brand,
                        onPressed: () => open(context, h),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
