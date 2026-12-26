import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'address_picker.dart';
import 'models.dart';
import 'places.dart';
import 'screens/map_pick.dart';
import 'theme.dart';

/// اللي كتبه الزبون بصفحة إتمام الطلب.
class DeliveryDraft {
  bool forOther = false;
  String governorate = 'درعا';
  String? city;
  String link = ''; // دبوس مكان التسليم
  String pinName = '';
  bool keep = true; // احفظ العنوان
  bool hideSender = false;
  final recipientName = TextEditingController();
  final recipientPhone = TextEditingController();
  final neighborhood = TextEditingController();
  final details = TextEditingController();
  final building = TextEditingController();
  final floor = TextEditingController();
  final courierNote = TextEditingController();
  final giftMessage = TextEditingController();

  List<TextEditingController> get _all => [
        recipientName,
        recipientPhone,
        neighborhood,
        details,
        building,
        floor,
        courierNote,
        giftMessage,
      ];

  /// عند التبديل بين «إليّ» و«لشخص تاني»، حتى ما يختلط العنوانين.
  void reset(bool other) {
    forOther = other;
    governorate = 'درعا';
    city = null;
    link = '';
    pinName = '';
    hideSender = false;
    for (final c in _all) {
      c.clear();
    }
  }

  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
  }

  /// شو ناقص قبل الخريطة، أو null.
  String? get missing {
    if (forOther &&
        (recipientName.text.trim().isEmpty ||
            recipientPhone.text.trim().length < 9)) {
      return 'اكتب اسم المستلم ورقم هاتفه';
    }
    if (city == null || details.text.trim().isEmpty) {
      return 'اختار المدينة واكتب العنوان التفصيلي';
    }
    return null;
  }

  /// العنوان بسطر واحد، متل ما بيظهر بالطلب.
  String get line => [
        neighborhood.text.trim(),
        details.text.trim(),
        if (building.text.trim().isNotEmpty) 'بناء ${building.text.trim()}',
        if (floor.text.trim().isNotEmpty) 'طابق ${floor.text.trim()}',
      ].where((p) => p.isNotEmpty).join('، ');

  Recipient recipient(String name, String phone) => Recipient(
        forOther: forOther,
        name: forOther ? recipientName.text.trim() : name,
        phone: forOther ? recipientPhone.text.trim() : phone,
        governorate: governorate,
        city: city ?? '',
        neighborhood: neighborhood.text.trim(),
        details: details.text.trim(),
        building: building.text.trim(),
        floor: floor.text.trim(),
        courierNote: courierNote.text.trim(),
        giftMessage: forOther ? giftMessage.text.trim() : '',
        hideSender: forOther && hideSender,
      );

  /// بيفتح الخريطة. لشخص تاني ما منستعمل GPS صاحب الحساب.
  Future<bool> pin(BuildContext context, {bool current = false}) async {
    final chosen = city;
    if (chosen == null) return false;
    final picked = await pinDelivery(context,
        governorate: governorate,
        area: chosen,
        detail: [neighborhood.text.trim(), details.text.trim()]
            .where((p) => p.isNotEmpty)
            .join('، '),
        link: link,
        gps: !forOther,
        current: current);
    if (picked == null) return false;
    link = 'https://maps.google.com/?q=${picked.lat},${picked.lng}';
    pinName = picked.name;
    return true;
  }

  Map<String, String> toSaved() => {
        'governorate': governorate,
        'city': city ?? '',
        'neighborhood': neighborhood.text.trim(),
        'details': details.text.trim(),
        'building': building.text.trim(),
        'floor': floor.text.trim(),
        'link': link,
        'pinName': pinName,
      };

  void fill(Map<String, String> a) {
    final g = a['governorate'] ?? '';
    governorate = places.containsKey(g) ? g : 'درعا';
    city = a['city'];
    neighborhood.text = a['neighborhood'] ?? '';
    details.text = a['details'] ?? '';
    building.text = a['building'] ?? '';
    floor.text = a['floor'] ?? '';
    link = a['link'] ?? '';
    pinName = a['pinName'] ?? '';
  }
}

/// عناويني المحفوظة على التلفون، لكل حساب لحاله.
Future<List<Map<String, String>>> savedAddresses(String? uid) async {
  try {
    final store = await SharedPreferences.getInstance();
    return [
      for (final s in store.getStringList('addresses_$uid') ?? const <String>[])
        Map<String, String>.from(jsonDecode(s) as Map)
    ];
  } catch (_) {
    return [];
  }
}

Future<void> storeAddresses(
    String? uid, List<Map<String, String>> list) async {
  try {
    final store = await SharedPreferences.getInstance();
    await store.setStringList(
        'addresses_$uid', [for (final a in list.take(5)) jsonEncode(a)]);
  } catch (_) {}
}

class DeliveryForm extends StatefulWidget {
  final DeliveryDraft draft;
  final String? uid;
  final TextEditingController name;
  final TextEditingController phone;
  final VoidCallback onChanged;
  const DeliveryForm(
      {super.key,
      required this.draft,
      required this.uid,
      required this.name,
      required this.phone,
      required this.onChanged});

  @override
  State<DeliveryForm> createState() => _DeliveryFormState();
}

class _DeliveryFormState extends State<DeliveryForm> {
  List<Map<String, String>> saved = [];

  DeliveryDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    savedAddresses(widget.uid).then((list) {
      if (mounted) setState(() => saved = list);
    });
  }

  void change(VoidCallback f) {
    setState(f);
    widget.onChanged();
  }

  Future<void> pin({bool current = false}) async {
    if (d.city == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اختار المدينة أولاً')));
      return;
    }
    final done = await d.pin(context, current: current);
    if (done && mounted) change(() {});
  }

  Widget input(TextEditingController c, String label,
          {TextInputType? keyboard, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          minLines: 1,
          maxLines: lines,
          maxLength: lines > 1 ? 300 : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.home_outlined),
                  label: Text('إلى موقعي')),
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.card_giftcard),
                  label: Text('لشخص تاني')),
            ],
            selected: {d.forOther},
            onSelectionChanged: (s) => change(() => d.reset(s.first)),
          ),
          const SizedBox(height: 12),
          if (d.forOther) ...[
            input(d.recipientName, 'اسم المستلم'),
            input(d.recipientPhone, 'رقم هاتف المستلم',
                keyboard: TextInputType.phone),
          ] else ...[
            input(widget.name, 'الاسم'),
            input(widget.phone, 'رقم الهاتف', keyboard: TextInputType.phone),
            if (saved.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final a in saved)
                      InputChip(
                        label: Text('${a['city']}، ${a['details']}',
                            overflow: TextOverflow.ellipsis),
                        onPressed: () => change(() => d.fill(a)),
                        onDeleted: () {
                          setState(() => saved.remove(a));
                          storeAddresses(widget.uid, saved);
                        },
                      ),
                  ],
                ),
              ),
          ],
          PickField(
            label: 'المحافظة',
            value: d.governorate,
            icon: Icons.map_outlined,
            options: places.keys.toList(),
            onPicked: (v) => change(() {
              if (v == d.governorate) return;
              d.governorate = v;
              d.city = null;
              d.link = '';
            }),
          ),
          PickField(
            label: 'المدينة أو البلدة',
            value: d.city,
            icon: Icons.location_city,
            options: places[d.governorate]!,
            custom: true,
            onPicked: (v) => change(() {
              if (v != d.city) d.link = '';
              d.city = v;
            }),
          ),
          input(d.neighborhood, 'المنطقة أو الحي (اختياري)'),
          input(d.details, 'العنوان التفصيلي: شارع، بناء، أقرب معلم',
              lines: 2),
          Row(
            children: [
              Expanded(child: input(d.building, 'رقم البناء (اختياري)')),
              const SizedBox(width: 8),
              Expanded(child: input(d.floor, 'الطابق (اختياري)')),
            ],
          ),
          if (!d.forOther)
            OutlinedButton.icon(
              onPressed: () => pin(current: true),
              icon: const Icon(Icons.my_location, color: gold),
              label: const Text('استخدم موقعي الحالي (GPS)'),
            ),
          OutlinedButton.icon(
            onPressed: pin,
            icon: Icon(
                d.link.isEmpty ? Icons.pin_drop_outlined : Icons.check_circle,
                color: gold),
            label: Text(d.link.isEmpty
                ? 'حدد الموقع على الخريطة'
                : 'عدّل الموقع على الخريطة'),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(
                d.link.isEmpty
                    ? 'لسا ما تثبّت الموقع'
                    : 'تثبّت الموقع ✓ ${d.pinName}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, fontSize: 12)),
          ),
          if (!d.forOther)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: d.keep,
              title: const Text('احفظ العنوان للمرة الجاية'),
              onChanged: (v) => change(() => d.keep = v ?? false),
            ),
          input(d.courierNote, 'ملاحظة للمندوب (اختياري)', lines: 2),
          if (d.forOther) ...[
            input(d.giftMessage, 'رسالة مع الهدية (اختياري)', lines: 3),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: d.hideSender,
              title: const Text('لا تذكروا اسمي للمستلم'),
              onChanged: (v) => change(() => d.hideSender = v),
            ),
          ],
        ],
      );
}
