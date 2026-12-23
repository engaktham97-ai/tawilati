import 'package:flutter/material.dart';

import '../anim.dart';
import '../repository.dart';
import '../theme.dart';
import '../typewriter.dart';
import '../widgets.dart';
import 'home_screen.dart';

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

  void filters() {
    final repo = widget.repo;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: bg2,
      builder: (_) => StatefulBuilder(
        builder: (context, refresh) {
          void update(VoidCallback change) {
            change();
            setState(() {});
            if (context.mounted) refresh(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('فلترة', style: Theme.of(context).textTheme.titleLarge),
                  Wrap(
                    spacing: 14,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      picker(
                          List.generate(10, (i) => i + 1),
                          repo.guests,
                          (v) => '$v أشخاص',
                          (v) => update(() => repo.search(newGuests: v))),
                      TextButton(
                          onPressed: () async {
                            await pickDate();
                            update(() {});
                          },
                          child: Text(formatDay(repo.date))),
                      picker(Repository.hours, repo.hour, (v) => '$v:00',
                          (v) => update(() => repo.search(newHour: v))),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in Repository.types)
                        FilterChip(
                          avatar:
                              Icon(categories[t]!.$2, color: gold, size: 18),
                          label: Text(t),
                          selected: type == t,
                          selectedColor: brand,
                          onSelected: (on) =>
                              update(() => type = on ? t : null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final list = repo.nearest(repo.venues
        .where((v) => v.active)
        .where((v) => type == null || v.type == type)
        .where((v) =>
            v.name.contains(query.trim()) ||
            v.menu.any((i) => i.name.contains(query.trim()))));
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color));

    return Container(
      // تدرّج بنفس ألوان التطبيق
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg, bg2, brand],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: query,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: cardColor,
                    prefixIcon: const Icon(Icons.search, color: gold),
                    hintText: 'ابحث عن مطعم أو كافيه...',
                    enabledBorder: border(line),
                    focusedBorder: border(gold),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'فلترة',
                onPressed: filters,
                style: IconButton.styleFrom(
                  backgroundColor: cardColor,
                  fixedSize: const Size.square(56),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: line)),
                ),
                icon: const Icon(Icons.tune, color: gold),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Typewriter('Booking Advisor'),
          const SizedBox(height: 28),
          const Text('مطاعم قد تهمك',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (list.isEmpty) const Center(child: Text('لا توجد نتائج')),
          for (final (i, v) in list.indexed)
            FadeSlideIn(
              index: i,
              // مستطيل فيه اسم المكان فقط
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: cardBox(),
                child: ListTile(
                  title: Text(v.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  onTap: () => openVenue(context, repo, v),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String formatDay(DateTime t) => '${t.day}/${t.month}';
