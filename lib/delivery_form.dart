import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'address_picker.dart';
import 'models.dart';
import 'places.dart';
import 'share.dart';
import 'theme.dart';

/// اللي كتبه الزبون بصفحة إتمام الطلب.
class DeliveryDraft {
  bool forOther = false;
  String governorate = 'درعا';
  String? city;
  String link = ''; // موقع مكان التسليم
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

  Map<String, String> toSaved() => {
        'governorate': governorate,
        'city': city ?? '',
        'neighborhood': neighborhood.text.trim(),
        'details': details.text.trim(),
        'building': building.text.trim(),
        'floor': floor.text.trim(),
        'link': link,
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
  bool opened = false; // الزبون وصل لخانة العنوان التفصيلي
  bool busy = false;
  String? problem;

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

  Future<void> openMaps() async {
    final city = d.city;
    if (city == null) {
      setState(() => problem = 'اختار المدينة أولاً');
      return;
    }
    await openLink(
        context,
        Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': '${city.replaceFirst('مدينة ', '')}، ${d.governorate}، سوريا',
        }).toString());
  }

  Future<void> paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final link = mapsLink(data?.text ?? '');
    if (!mounted) return;
    change(() {
      problem = link == null
          ? 'ما في موقع منسوخ. بخرائط جوجل اضغط مشاركة ثم نسخ'
          : null;
      if (link != null) d.link = link;
    });
  }

  Future<void> locate() async {
    setState(() {
      busy = true;
      problem = null;
    });
    String? failed;
    String? link;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        failed = 'شغّل الموقع (GPS) وجرّب مرة تانية';
      } else if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        failed = 'لازم تسمح للتطبيق يعرف موقعك';
      } else {
        final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 30)));
        link = 'https://maps.google.com/?q=${p.latitude},${p.longitude}';
      }
    } catch (_) {
      failed = 'ما قدرنا نحدد موقعك، اختاره من خرائط جوجل';
    }
    if (!mounted) return;
    change(() {
      busy = false;
      problem = failed;
      if (link != null) d.link = link;
    });
  }

  Widget options() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // لشخص تاني ما منستعمل موقع صاحب الحساب
            if (!d.forOther)
              OutlinedButton.icon(
                onPressed: busy ? null : locate,
                icon: const Icon(Icons.my_location, color: gold),
                label: Text(busy ? 'لحظة...' : 'حدد موقعي الحالي'),
              ),
            OutlinedButton.icon(
              onPressed: openMaps,
              icon: const Icon(Icons.map, color: gold),
              label: const Text('اختر مكان التوصيل من خرائط جوجل'),
            ),
            const Text(
                'بخرائط جوجل: اضغط مطوّلاً على المكان، ثم مشاركة ← نسخ، وارجع لهون',
                style: TextStyle(color: muted, fontSize: 11)),
            FilledButton.icon(
              onPressed: paste,
              icon: const Icon(Icons.content_paste),
              label: const Text('الصق الموقع اللي نسخته'),
            ),
            if (problem != null)
              Text(problem!, style: const TextStyle(color: Colors.redAccent)),
            if (d.link.isNotEmpty)
              TextButton.icon(
                onPressed: () => openLink(context, d.link),
                icon: const Icon(Icons.check_circle, color: gold),
                label: const Text('انضاف الموقع، اضغط لتشوفه'),
              ),
          ],
        ),
      );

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
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (on) {
              if (on && !opened) setState(() => opened = true);
            },
            child: input(d.details, 'العنوان التفصيلي: شارع، بناء، أقرب معلم',
                lines: 2),
          ),
          if (opened || d.details.text.isNotEmpty || d.link.isNotEmpty)
            options(),
          Row(
            children: [
              Expanded(child: input(d.building, 'رقم البناء (اختياري)')),
              const SizedBox(width: 8),
              Expanded(child: input(d.floor, 'الطابق (اختياري)')),
            ],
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
