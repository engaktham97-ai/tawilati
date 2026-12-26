import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'area_map.dart';
import 'menu_editor.dart';
import 'role_screens.dart';

/// للمدير: إضافة محل أو سائق من داخل التطبيق.
class AddHubPage extends StatelessWidget {
  final Repository repo;
  const AddHubPage({super.key, required this.repo});

  Widget tile(IconData icon, String title, VoidCallback onTap,
          [String? subtitle]) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right, color: muted),
          onTap: onTap,
        ),
      );

  Future<void> addDriver(BuildContext context) async {
    var id = '', name = '', phone = '';
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('إضافة سائق دليفري'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  onChanged: (v) => name = v,
                  decoration: const InputDecoration(labelText: 'اسم السائق')),
              TextField(
                  onChanged: (v) => phone = v,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقمه')),
              TextField(
                  onChanged: (v) => id = v,
                  decoration: const InputDecoration(
                      labelText: 'معرّف جهازه',
                      helperMaxLines: 3,
                      helperText:
                          'بيلاقيه عنده بأسفل «الحساب الشخصي» بعد ما يعمل حساب')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('إضافة')),
        ],
      ),
    );
    if (ok != true) return;
    if (name.trim().isEmpty ||
        phone.trim().length < 9 ||
        id.trim().isEmpty ||
        id.contains('/')) {
      messenger.showSnackBar(
          const SnackBar(content: Text('عبّي الاسم والرقم والمعرّف')));
      return;
    }
    final error = await repo.addDriver(id.trim(), name.trim(), phone.trim());
    messenger
        .showSnackBar(SnackBar(content: Text(error ?? 'انضاف السائق')));
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final type in Repository.types)
            tile(
                Icons.add_business,
                'إضافة $type',
                () => openRole(context, repo, 'إضافة $type',
                    (_) => VenueForm(repo: repo, type: type))),
          tile(Icons.two_wheeler, 'إضافة سائق دليفري',
              () => addDriver(context)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('عدّل محل موجود (صور، أقسام، منيو)',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          for (final v in repo.venues)
            tile(
                Icons.edit,
                v.name,
                () => openRole(context, repo, v.name,
                    (_) => MenuEditor(repo: repo, initial: v)),
                '${v.type} · ${v.area}'),
        ],
      );
}

/// معلومات المحل، للإضافة أو التعديل.
class VenueForm extends StatefulWidget {
  final Repository repo;
  final String type;
  final Venue? edit;
  const VenueForm(
      {super.key, required this.repo, required this.type, this.edit});

  @override
  State<VenueForm> createState() => _VenueFormState();
}

class _VenueFormState extends State<VenueForm> {
  late final name = TextEditingController(text: widget.edit?.name);
  late final phone = TextEditingController(text: widget.edit?.phone);
  late final area = TextEditingController(text: widget.edit?.area);
  late String type = widget.edit?.type ?? widget.type;
  late bool delivers = widget.edit?.deliveryFees.isNotEmpty ?? true;
  DeliverySpot? spot;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    area.dispose();
    super.dispose();
  }

  Future<void> pickSpot() async {
    final picked = await Navigator.of(context).push<DeliverySpot>(
        MaterialPageRoute(builder: (_) => const AreaMapPage()));
    if (picked == null || !mounted) return;
    setState(() {
      spot = picked;
      if (area.text.trim().isEmpty) {
        area.text = picked.city.isEmpty
            ? picked.governorate
            : '${picked.governorate} - ${picked.city}';
      }
    });
  }

  Future<void> save() async {
    final repo = widget.repo;
    final title = name.text.trim();
    final old = widget.edit;
    if (title.isEmpty ||
        title.contains('/') ||
        phone.text.trim().length < 9 ||
        area.text.trim().isEmpty) {
      setState(() => error = 'اكتب الاسم والعنوان ورقم من 9 خانات');
      return;
    }
    if (old == null && repo.venues.any((v) => v.name == title)) {
      setState(() => error = 'في محل بنفس الاسم');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final failure = await repo.saveVenue(old?.name ?? title,
        type: type,
        area: area.text.trim(),
        phone: phone.text.trim(),
        delivers: delivers,
        isNew: old == null);
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        busy = false;
        error = failure;
      });
      return;
    }
    final saved =
        repo.venues.where((v) => v.name == (old?.name ?? title)).firstOrNull;
    final point = spot;
    if (saved != null && point != null) {
      await repo.setVenuePoint(saved, point.lat, point.lng);
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    // محل جديد: منكمل بالصور والمنيو
    if (old == null && saved != null) {
      openRole(navigator.context, repo, saved.name,
          (_) => MenuEditor(repo: repo, initial: saved));
    }
  }

  Widget input(TextEditingController c, String label,
          {TextInputType? keyboard, bool enabled = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          enabled: enabled,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          input(name, 'اسم المحل', enabled: widget.edit == null),
          Wrap(
            spacing: 8,
            children: [
              for (final t in Repository.types)
                ChoiceChip(
                  label: Text(t),
                  selected: type == t,
                  selectedColor: brand,
                  onSelected: (_) => setState(() => type = t),
                ),
            ],
          ),
          const SizedBox(height: 12),
          input(phone, 'رقم المحل', keyboard: TextInputType.phone),
          input(area, 'العنوان'),
          OutlinedButton.icon(
            onPressed: pickSpot,
            icon: Icon(spot == null ? Icons.map : Icons.check_circle,
                color: gold),
            label: const Text('حدد موقع المحل على الخريطة'),
          ),
          SwitchListTile(
            title: const Text('عنده توصيل'),
            value: delivers,
            onChanged: (v) => setState(() => delivers = v),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: danger)),
          FilledButton.icon(
            onPressed: busy ? null : save,
            icon: const Icon(Icons.check),
            label: Text(busy
                ? 'عم نحفظ...'
                : widget.edit == null
                    ? 'احفظ وكمّل بالصور والمنيو'
                    : 'احفظ التعديل'),
          ),
        ],
      );
}
