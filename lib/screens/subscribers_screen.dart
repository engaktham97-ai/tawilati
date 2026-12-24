import '../address_picker.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../models.dart';
import '../repository.dart';
import '../theme.dart';

class SubscribersScreen extends StatefulWidget {
  final Repository repo;
  const SubscribersScreen({super.key, required this.repo});

  @override
  State<SubscribersScreen> createState() => _SubscribersScreenState();
}

class _SubscribersScreenState extends State<SubscribersScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  String type = 'مطعم';
  String governorate = 'درعا';
  String? area;
  bool delivers = false;
  final shamCash = TextEditingController();
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    shamCash.dispose();
    super.dispose();
  }

  void report(String? message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message ?? 'انحفظ')));
  }

  Future<void> add() async {
    final title = name.text.trim();
    if (title.isEmpty || title.contains('/') || phone.text.trim().length < 9) {
      setState(() => error = 'اكتب اسم المكان ورقم من 9 خانات على الأقل');
      return;
    }
    if (widget.repo.venues.any((v) => v.name == title)) {
      setState(() => error = 'في مكان بنفس الاسم');
      return;
    }
    setState(() => error = null);
    final failure = await widget.repo.addVenue(title, type, area == null ? governorate : '$governorate - $area',
        phone.text.trim(), shamCash.text.trim(), delivers);
    if (!mounted) return;
    report(failure);
    if (failure == null) {
      name.clear();
      phone.clear();
      shamCash.clear();
    }
  }

  Future<void> link(Venue venue) async {
    var text = '';
    final id = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('معرّف صاحب ${venue.name}'),
        content: TextField(
          autofocus: true,
          onChanged: (v) => text = v,
          decoration: const InputDecoration(
              hintText: 'من صفحة «الحساب» على تلفونه'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(text.trim()),
            child: const Text('ربط'),
          ),
        ],
      ),
    );
    if (id == null || id.isEmpty || id.contains('/')) return;
    report(await widget.repo.setOwner(id, venue));
  }

  Widget choices(
          List<String> values, String selected, ValueChanged<String> onPick) =>
      Wrap(
        spacing: 8,
        children: [
          for (final v in values)
            ChoiceChip(
              label: Text(v),
              selected: v == selected,
              selectedColor: brand,
              onSelected: (_) => setState(() => onPick(v)),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final venues = widget.repo.venues;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('المطاعم المشتركة',
              style: Theme.of(context).textTheme.titleLarge),
          Text(
              '${venues.where((v) => v.active).length} فعّال من ${venues.length}',
              style: const TextStyle(color: muted)),
          for (final v in venues)
            Container(
              margin: const EdgeInsets.only(top: 12),
              decoration: cardBox(),
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(v.name),
                    subtitle: Text(
                        '${v.type} - ${v.area} · ${v.active ? 'فعّال' : 'موقوف'}'),
                    value: v.active,
                    onChanged: (_) async => report(await widget.repo.toggle(v)),
                  ),
                  TextButton.icon(
                    onPressed: () => link(v),
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('ربط صاحب المحل'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Text('إضافة مطعم', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'اسم المكان')),
          const SizedBox(height: 12),
          TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'هاتف المطعم')),
          const SizedBox(height: 12),
          TextField(
              controller: shamCash,
              decoration: const InputDecoration(
                  labelText: 'حساب شام كاش (اختياري)')),
          const SizedBox(height: 8),
          choices(Repository.types, type, (v) => type = v),
          const SizedBox(height: 10),
          PlacePicker(
            governorate: governorate,
            area: area,
            onChanged: (g, a) => setState(() {
              governorate = g;
              area = a;
            }),
          ),
          SwitchListTile(
            title: const Text('عنده توصيل'),
            value: delivers,
            onChanged: (v) => setState(() => delivers = v),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Color(0xFFB3261E))),
          const SizedBox(height: 8),
          FilledButton.icon(
              onPressed: add,
              icon: const Icon(Icons.add_business),
              label: const Text('إضافة')),
        ],
      ),
    );
  }
}
