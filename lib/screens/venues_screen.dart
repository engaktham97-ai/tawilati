import 'package:flutter/material.dart';

import '../repository.dart';
import '../theme.dart';
import 'venue_screen.dart';

class VenuesScreen extends StatefulWidget {
  final Repository repo;
  final VoidCallback onLeave;
  const VenuesScreen({super.key, required this.repo, required this.onLeave});

  @override
  State<VenuesScreen> createState() => _VenuesScreenState();
}

class _VenuesScreenState extends State<VenuesScreen> {
  String query = '';
  String? area;
  String? type;

  @override
  Widget build(BuildContext context) {
    final user = widget.repo.user;
    final list = widget.repo.venues
        .where((v) => v.active)
        .where((v) => area == null || v.area == area)
        .where((v) => type == null || v.type == type)
        .where((v) => v.name.contains(query.trim()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('أهلاً ${user?.name ?? 'ضيف'}',
                  style: const TextStyle(color: muted)),
            ),
            TextButton(
              onPressed: widget.onLeave,
              child: Text(user == null ? 'تسجيل الدخول' : 'خروج'),
            ),
          ],
        ),
        Text('احجز طاولتك بثواني',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: query,
          decoration:
              const InputDecoration(hintText: 'ابحث عن مطعم أو كافيه أو ملاهي'),
          onChanged: (value) => setState(() => query = value),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final t in Repository.types)
              FilterChip(
                label: Text(t),
                selected: type == t,
                selectedColor: brand,
                onSelected: (on) => setState(() => type = on ? t : null),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('الكل'),
              selected: area == null,
              selectedColor: brand,
              onSelected: (_) => setState(() => area = null),
            ),
            for (final a in Repository.areas)
              ChoiceChip(
                label: Text(a),
                selected: area == a,
                selectedColor: brand,
                onSelected: (_) => setState(() => area = a),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty) const Center(child: Text('لا توجد نتائج')),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.62,
          children: [
            for (final v in list)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: cardBox(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SizedBox(
                          width: double.infinity, child: Picture(v.name)),
                    ),
                    const SizedBox(height: 6),
                    Text(v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${v.type} - ${v.area}',
                        style: const TextStyle(color: muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              VenueScreen(repo: widget.repo, venue: v),
                        ),
                      ),
                      child: const Text('التفاصيل'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
