import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../verification.dart';
import '../widgets.dart';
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
              SizedBox(
                height: 140,
                child: Stack(
                  children: [
                    Positioned.fill(child: heroPicture(venue.name)),
                    // يظهر فقط إذا حدد المكان أوقات دوامه
                    if (repo.workingHours(venue) != null)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: OpenSticker(
                            repo.isOpenAt(venue, DateTime.now().hour)),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Row(children: [
                      Flexible(
                        child: Text(venue.name,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                      VerifyBadge(
                          repo.venueVerified(venue.name) ? 'merchant' : null),
                    ]),
                  ),
                  HeartButton(
                    on: repo.favorites.contains(venue),
                    onPressed: () => repo.toggleFavorite(venue),
                  ),
                ],
              ),
              Text(
                  '${repo.rating(venue)} · ${venue.type} · ${venue.area}'
                  '${repo.distanceKm(venue) == null ? '' : ' · يبعد ${repo.distanceKm(venue)!.toStringAsFixed(1)} كم'}',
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

class OpenSticker extends StatelessWidget {
  final bool open;
  const OpenSticker(this.open, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: open ? success : danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(open ? 'مفتوح' : 'مسكّر',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      );
}
