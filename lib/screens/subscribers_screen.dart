import 'package:flutter/material.dart';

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
  String area = Repository.areas.first;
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

  void add() {
    if (name.text.trim().isEmpty || phone.text.trim().length < 9) {
      setState(() => error = 'اكتب اسم المكان ورقم من 9 خانات على الأقل');
      return;
    }
    widget.repo.addVenue(Repository.sample(name.text.trim(), type, area,
        phone: phone.text.trim(), delivers: delivers,
        shamCash: shamCash.text.trim()));
    name.clear();
    phone.clear();
    shamCash.clear();
    setState(() => error = null);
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
              child: SwitchListTile(
                title: Text(v.name),
                subtitle: Text(
                    '${v.type} - ${v.area} · ${v.active ? 'فعّال' : 'موقوف'}'),
                value: v.active,
                onChanged: (_) => widget.repo.toggle(v),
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
          choices(Repository.areas, area, (v) => area = v),
          SwitchListTile(
            title: const Text('عنده توصيل'),
            value: delivers,
            onChanged: (v) => setState(() => delivers = v),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Color(0xFFFF9D80))),
          const SizedBox(height: 8),
          FilledButton(onPressed: add, child: const Text('إضافة')),
        ],
      ),
    );
  }
}
