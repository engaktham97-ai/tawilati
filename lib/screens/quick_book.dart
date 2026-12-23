import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'venue_screen.dart';

/// حجز سريع: اختر المكان فتفتح نافذة الحجز مباشرة.
Future<void> quickBook(BuildContext context, Repository repo) async {
  final venues = repo.nearest(repo.venues.where((v) => v.active));
  if (venues.isEmpty) return;
  var venue = venues.first;
  if (venues.length > 1) {
    final chosen = await showModalBottomSheet<Venue>(
      context: context,
      backgroundColor: bg2,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final v in venues)
              ListTile(
                leading: const Icon(Icons.storefront, color: gold),
                title: Text(v.name),
                subtitle: Text(v.area),
                onTap: () => Navigator.of(sheet).pop(v),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    venue = chosen;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => VenueScreen(
          repo: repo, venue: venue, initialHour: repo.hour)));
}
