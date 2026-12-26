import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'area.dart';
import 'models.dart';
import 'screens/area_map.dart';
import 'share.dart';
import 'theme.dart';

/// اللي اختاره الزبون بصفحة إتمام الطلب.
class DeliveryDraft {
  bool forOther = false;
  String governorate = 'درعا';
  String city = '';
  String link = ''; // موقع مكان التسليم
  String place = ''; // اسم المكان من الخريطة
  bool keep = true; // احفظ العنوان
  bool hideSender = false;
  final label = TextEditingController(); // البيت، الشغل...
  final recipientName = TextEditingController();
  final recipientPhone = TextEditingController();
  final courierNote = TextEditingController();
  final giftMessage = TextEditingController();

  /// عند التبديل بين «إليّ» و«لشخص تاني»، حتى ما يختلط العنوانين.
  void reset(bool other) {
    forOther = other;
    governorate = 'درعا';
    city = '';
    link = '';
    place = '';
    hideSender = false;
    for (final c in [
      label,
      recipientName,
      recipientPhone,
      courierNote,
      giftMessage
    ]) {
      c.clear();
    }
  }

  void dispose() {
    label.dispose();
    recipientName.dispose();
    recipientPhone.dispose();
    courierNote.dispose();
    giftMessage.dispose();
  }

  String? get missing {
    if (forOther &&
        (recipientName.text.trim().isEmpty ||
            recipientPhone.text.trim().length < 9)) {
      return 'اكتب اسم المستلم ورقم هاتفه';
    }
    if (link.isEmpty) return 'اختر مكان التوصيل';
    return null;
  }

  /// العنوان بسطر واحد، متل ما بيظهر بالطلب.
  String get line {
    final text = [
      label.text.trim(),
      place.isEmpty ? 'موقع محدد على الخريطة' : place,
    ].where((p) => p.isNotEmpty).join('، ');
    return text.length > 450 ? text.substring(0, 450) : text;
  }

  String get area => city.isEmpty ? governorate : '$governorate - $city';

  Recipient recipient(String name, String phone) => Recipient(
        forOther: forOther,
        name: forOther ? recipientName.text.trim() : name,
        phone: forOther ? recipientPhone.text.trim() : phone,
        governorate: governorate,
        city: city,
        details: line,
        courierNote: courierNote.text.trim(),
        giftMessage: forOther ? giftMessage.text.trim() : '',
        hideSender: forOther && hideSender,
      );

  void choose(DeliverySpot spot) {
    governorate = spot.governorate;
    city = spot.city;
    place = spot.name;
    link = 'https://maps.google.com/?q=${spot.lat},${spot.lng}';
    label.clear();
  }

  Map<String, String> toSaved() => {
        'governorate': governorate,
        'city': city,
        'place': place,
        'label': label.text.trim(),
        'link': link,
      };

  void fill(Map<String, String> a) {
    governorate = a['governorate'] ?? 'درعا';
    city = a['city'] ?? '';
    place = a['place'] ?? a['details'] ?? '';
    label.text = a['label'] ?? '';
    link = a['link'] ?? '';
  }
}

int _uses(Map<String, String> a) => int.tryParse(a['uses'] ?? '') ?? 0;

/// عناويني المحفوظة على التلفون، الأكثر استعمالاً أولاً.
Future<List<Map<String, String>>> savedAddresses(String? uid) async {
  try {
    final store = await SharedPreferences.getInstance();
    return [
      for (final s in store.getStringList('addresses_$uid') ?? const <String>[])
        Map<String, String>.from(jsonDecode(s) as Map)
    ]..sort((a, b) => _uses(b).compareTo(_uses(a)));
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

/// بعد نجاح الطلب: بيزيد عدّاد العنوان، أو بيضيفه إذا طلب الزبون حفظه.
Future<void> rememberAddress(
    String? uid, Map<String, String> entry, bool keep) async {
  final list = await savedAddresses(uid);
  final i = list.indexWhere((a) => a['link'] == entry['link']);
  if (i >= 0) {
    list[i] = {...entry, 'uses': '${_uses(list[i]) + 1}'};
  } else if (keep) {
    // العنوان الجديد بياخد مكان الأقل استعمالاً إذا امتلت القائمة
    list.insert(list.length > 4 ? 4 : list.length, {...entry, 'uses': '1'});
  } else {
    return;
  }
  await storeAddresses(uid, list);
}

InputDecoration _label(String text) => InputDecoration(labelText: text);

Widget _input(TextEditingController c, String label,
        {TextInputType? keyboard, int lines = 1}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: keyboard,
        minLines: 1,
        maxLines: lines,
        maxLength: lines > 1 ? 300 : null,
        decoration: _label(label),
      ),
    );

/// أعلى الصفحة: مين المستلم، والعناوين المعتادة.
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

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.home_outlined),
                  label: Text('إلي')),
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
            _input(d.recipientName, 'اسم المستلم'),
            _input(d.recipientPhone, 'رقم هاتف المستلم',
                keyboard: TextInputType.phone),
            _input(d.giftMessage, 'رسالة مع الهدية (اختياري)', lines: 3),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: d.hideSender,
              title: const Text('لا تذكروا اسمي للمستلم'),
              onChanged: (v) => change(() => d.hideSender = v),
            ),
          ] else ...[
            _input(widget.name, 'الاسم'),
            _input(widget.phone, 'رقم الهاتف', keyboard: TextInputType.phone),
            if (saved.isNotEmpty) ...[
              const Text('بتوصّل عادةً على:',
                  style: TextStyle(color: muted, fontSize: 12)),
              for (final a in saved)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  decoration: cardBox(),
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                        d.link == a['link']
                            ? Icons.check_circle
                            : Icons.history,
                        color: gold),
                    title: Text(
                        (a['label'] ?? '').isNotEmpty
                            ? a['label']!
                            : a['place'] ?? a['details'] ?? 'عنوان محفوظ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                        [a['governorate'], a['city']]
                            .where((p) => (p ?? '').isNotEmpty)
                            .join(' - '),
                        style: const TextStyle(fontSize: 11)),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        setState(() => saved.remove(a));
                        storeAddresses(widget.uid, saved);
                      },
                    ),
                    onTap: () => change(() => d.fill(a)),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      );
}

/// أسفل الصفحة: «اختر مكان التوصيل» بخيارين.
class DeliveryPlace extends StatefulWidget {
  final DeliveryDraft draft;
  final VoidCallback onChanged;
  const DeliveryPlace(
      {super.key, required this.draft, required this.onChanged});

  @override
  State<DeliveryPlace> createState() => _DeliveryPlaceState();
}

class _DeliveryPlaceState extends State<DeliveryPlace> {
  bool open = false;
  bool busy = false;
  String? problem;

  DeliveryDraft get d => widget.draft;

  void done(DeliverySpot spot) {
    d.choose(spot);
    setState(() {
      open = false;
      busy = false;
    });
    widget.onChanged();
  }

  Future<void> mine() async {
    setState(() {
      busy = true;
      problem = null;
    });
    await ServiceArea.load();
    final (at, failed) = await currentSpot();
    final governorate = at == null ? null : ServiceArea.of(at);
    if (!mounted) return;
    if (at == null || governorate == null) {
      setState(() {
        busy = false;
        problem = failed ?? 'ما بنخدم هالمنطقة';
      });
      return;
    }
    final spot = await spotAt(at, governorate);
    if (mounted) done(spot);
  }

  Future<void> another() async {
    final spot = await Navigator.of(context).push<DeliverySpot>(
        MaterialPageRoute(builder: (_) => const AreaMapPage()));
    if (spot != null && mounted) done(spot);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: cardBox(),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                      d.link.isEmpty
                          ? Icons.location_on_outlined
                          : Icons.check_circle,
                      color: gold),
                  title: Text(
                      d.link.isEmpty ? 'اختر مكان التوصيل' : d.line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  subtitle: d.link.isEmpty ? null : Text(d.area),
                  trailing: Icon(
                      open ? Icons.expand_less : Icons.expand_more),
                  onTap: () => setState(() => open = !open),
                ),
                if (open) ...[
                  // لشخص تاني ما منستعمل موقع صاحب الحساب
                  if (!d.forOther)
                    ListTile(
                      leading: const Icon(Icons.my_location, color: gold),
                      title: Text(busy ? 'عم نحدد موقعك...' : 'موقعي الحالي'),
                      onTap: busy ? null : mine,
                    ),
                  ListTile(
                    leading: const Icon(Icons.add_location_alt, color: gold),
                    title: const Text('+ أضف عنوان جديد'),
                    onTap: busy ? null : another,
                  ),
                ],
              ],
            ),
          ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(problem!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: danger)),
            ),
          if (d.link.isNotEmpty) ...[
            TextButton.icon(
              onPressed: () => openLink(context, d.link),
              icon: const Icon(Icons.map),
              label: const Text('شوف المكان بخرائط جوجل'),
            ),
            if (!d.forOther) ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: d.keep,
                title: const Text('هل تريد حفظ هذا العنوان؟'),
                onChanged: (v) {
                  setState(() => d.keep = v ?? false);
                  widget.onChanged();
                },
              ),
              if (d.keep) _input(d.label, 'اسم للعنوان: البيت، الشغل (اختياري)'),
            ],
          ],
          const SizedBox(height: 8),
          _input(d.courierNote, 'ملاحظة للمندوب (اختياري)', lines: 2),
        ],
      );
}
