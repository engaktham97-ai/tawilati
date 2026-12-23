import 'package:flutter/material.dart';

import '../anim.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_screen.dart';
import 'venue_card.dart';

class SearchScreen extends StatefulWidget {
  final Repository repo;
  const SearchScreen({super.key, required this.repo});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String query = '';
  String? type;

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.repo.date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) widget.repo.search(newDate: picked);
  }

  Widget picker(List<int> values, int value, String Function(int) label,
          ValueChanged<int?> onChanged) =>
      DropdownButton<int>(
        value: value,
        underline: const SizedBox(),
        dropdownColor: bg2,
        items: [
          for (final v in values)
            DropdownMenuItem(value: v, child: Text(label(v))),
        ],
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final list = repo.venues
        .where((v) => v.active)
        .where((v) => type == null || v.type == type)
        .where((v) =>
            v.name.contains(query.trim()) ||
            v.menu.any((i) => i.name.contains(query.trim())))
        .toList();

    return RefreshCup(
      onRefresh: repo.refresh,
      children: [
        Text('البحث', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: cardBox(),
          child: Wrap(
            spacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              picker(List.generate(10, (i) => i + 1), repo.guests,
                  (v) => '$v أشخاص', (v) => repo.search(newGuests: v)),
              TextButton(
                  onPressed: pickDate, child: Text(formatDay(repo.date))),
              picker(Repository.hours, repo.hour, (v) => '$v:00',
                  (v) => repo.search(newHour: v)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          initialValue: query,
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search), hintText: 'مكان أو صنف'),
          onChanged: (value) => setState(() => query = value),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final t in Repository.types)
              FilterChip(
                avatar: Icon(categories[t]!.$2, color: gold, size: 18),
                label: Text(t),
                selected: type == t,
                selectedColor: brand,
                onSelected: (on) => setState(() => type = on ? t : null),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty) const Center(child: Text('لا توجد نتائج')),
        for (final (i, v) in list.indexed)
          FadeSlideIn(index: i, child: VenueCard(repo: repo, venue: v)),
      ],
    );
  }
}

String formatDay(DateTime t) => '${t.day}/${t.month}';
