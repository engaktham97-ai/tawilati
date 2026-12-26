import 'package:flutter/material.dart';

import '../delivery.dart';
import '../models.dart';
import '../repository.dart';
import '../theme.dart';

int? _number(String text) => int.tryParse(text.trim().replaceAllMapped(
    RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}'));

Widget _input(TextEditingController c, String label, {bool signed = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(signed: signed),
        decoration: InputDecoration(labelText: label),
      ),
    );

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));

/// إعدادات الإدارة: Delivery Pricing Settings
class DeliveryPricingPage extends StatefulWidget {
  final Repository repo;
  const DeliveryPricingPage({super.key, required this.repo});

  @override
  State<DeliveryPricingPage> createState() => _DeliveryPricingPageState();
}

class _DeliveryPricingPageState extends State<DeliveryPricingPage> {
  late final DeliverySettings now = widget.repo.delivery;
  late final rows = [
    for (var i = 0; i < now.count; i++)
      [for (var j = 0; j < 3; j++) _field(now.zones[i * 3 + j])]
  ];
  late final road = _field(now.roadPercent);
  late final limit = _field(now.adjustLimit);
  late final minOrder = _field(now.minOrder);
  late final freeOver = _field(now.freeOver);
  late final percent = _field(now.appPercent);
  late bool freeAll = now.freeAll;

  TextEditingController _field(int v) => TextEditingController(text: '$v');

  @override
  void dispose() {
    for (final c in [
      for (final r in rows) ...r,
      road,
      limit,
      minOrder,
      freeOver,
      percent
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final zones = <int>[];
    var last = 0;
    for (final r in rows) {
      final km = _number(r[0].text);
      final fee = _number(r[1].text);
      final due = _number(r[2].text);
      if (km == null || fee == null || due == null || fee < 0 || due < 0) {
        return _say(context, 'عبّي كل خانات الشرائح بأرقام صحيحة');
      }
      if (km <= last) return _say(context, 'لازم المسافات تكون متصاعدة');
      last = km;
      zones.addAll([km, fee, due]);
    }
    final values = [road, limit, minOrder, freeOver, percent]
        .map((c) => _number(c.text))
        .toList();
    if (values.any((v) => v == null || v < 0) ||
        values[0]! < 100 ||
        values[0]! > 250 ||
        values[4]! > 100) {
      return _say(context,
          'تأكد من الأرقام: معامل الطريق بين 100 و250، والعمولة لحد 100');
    }
    final error = await widget.repo.saveDelivery(DeliverySettings(
      zones: zones,
      roadPercent: values[0]!,
      adjustLimit: values[1]!,
      minOrder: values[2]!,
      freeOver: values[3]!,
      freeAll: freeAll,
      appPercent: values[4]!,
    ));
    if (mounted) _say(context, error ?? 'انحفظ');
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.repo.requests
        .whereType<Order>()
        .where((o) => o.status == BookingStatus.delivered);
    int total(int Function(Order) of) => done.fold(0, (s, o) => s + of(o));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('الأسعار هون اقتراح للمطعم، وهو بيكتب الأجرة النهائية',
            style: TextStyle(color: gold, fontSize: 12)),
        const Text('شرائح المسافة (بالليرة الجديدة)',
            style: TextStyle(fontWeight: FontWeight.bold)),
        for (final (i, r) in rows.indexed)
          Row(
            children: [
              Expanded(child: _input(r[0], 'لحد كم')),
              const SizedBox(width: 8),
              Expanded(child: _input(r[1], 'الأجرة')),
              const SizedBox(width: 8),
              Expanded(child: _input(r[2], 'للمندوب')),
              IconButton(
                onPressed: rows.length == 1
                    ? null
                    : () => setState(() => rows.removeAt(i)),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        const Text('آخر شريحة بتنطبق على كل المسافات الأبعد',
            style: TextStyle(color: muted, fontSize: 12)),
        TextButton.icon(
          onPressed: rows.length >= 15
              ? null
              : () => setState(() =>
                  rows.add([for (var j = 0; j < 3; j++) _field(0)])),
          icon: const Icon(Icons.add, color: gold),
          label: const Text('أضف شريحة'),
        ),
        _input(road, 'معامل الطريق % (130 = الخط المستقيم × 1.3)'),
        _input(limit, 'أقصى تعديل لصاحب المحل (زيادة أو نقصان)'),
        _input(minOrder, 'الحد الأدنى للطلب (0 = بدون)'),
        _input(freeOver, 'توصيل مجاني للطلب فوق (0 = بدون)'),
        _input(percent, 'عمولة ريفو من أجرة التوصيل %'),
        SwitchListTile(
          title: const Text('عرض: توصيل مجاني للكل على حساب ريفو'),
          value: freeAll,
          onChanged: (v) => setState(() => freeAll = v),
        ),
        FilledButton(onPressed: save, child: const Text('حفظ الإعدادات')),
        const SizedBox(height: 24),
        const Text('حساب الطلبات الواصلة',
            style: TextStyle(fontWeight: FontWeight.bold)),
        Text('أجور دفعها الزبائن: ${money(total((o) => o.fee))}'),
        Text('مستحقات المندوبين: ${money(total((o) => o.courierDue))}'),
        Text('صافي ريفو: ${money(total((o) => o.appFee))}'),
        Text(
            'رصيد المحلات: ${money(total((o) => o.fee - o.courierDue - o.appFee))}'),
      ],
    );
  }
}

/// إعدادات التاجر: Delivery Zones
class DeliveryZonesPage extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  const DeliveryZonesPage(
      {super.key, required this.repo, required this.venue});

  @override
  State<DeliveryZonesPage> createState() => _DeliveryZonesPageState();
}

class _DeliveryZonesPageState extends State<DeliveryZonesPage> {
  Repository get repo => widget.repo;
  late final maxKm = TextEditingController(
      text: '${repo.venueMaxKm(widget.venue) ?? 0}');
  late final adjust =
      TextEditingController(text: '${repo.venueAdjust(widget.venue)}');
  late bool free = repo.venueFree(widget.venue);

  @override
  void dispose() {
    maxKm.dispose();
    adjust.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final s = repo.delivery;
    final km = _number(maxKm.text);
    final change = _number(adjust.text);
    if (km == null || km < 0) {
      return _say(context, 'اكتب رقم الكيلومترات، أو 0 لكل المناطق');
    }
    if (change == null || change.abs() > s.adjustLimit) {
      return _say(
          context, 'التعديل المسموح من -${s.adjustLimit} لـ ${s.adjustLimit}');
    }
    final error = await repo.saveVenueZones(widget.venue, km, change, free);
    if (mounted) _say(context, error ?? 'انحفظ');
  }

  @override
  Widget build(BuildContext context) {
    final s = repo.delivery;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.venue.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        if (repo.point(widget.venue) == null)
          const Text('لازم تحفظ موقع المحل، بدونه ما بيشتغل التوصيل',
              style: TextStyle(color: danger)),
        OutlinedButton.icon(
          onPressed: () async {
            final error = await repo.saveVenueLocation(widget.venue);
            if (context.mounted) _say(context, error ?? 'انحفظ الموقع');
          },
          icon: const Icon(Icons.add_location_alt, color: gold),
          label: const Text('أنا بالمحل هلق: احفظ موقعه'),
        ),
        const SizedBox(height: 8),
        _input(maxKm, 'بوصّل لحد كم كيلومتر؟ (0 = كل المناطق)'),
        _input(adjust, 'تعديلك على الأجرة (مثلاً 10 أو -10)', signed: true),
        SwitchListTile(
          title: const Text('توصيل مجاني (على حساب المحل)'),
          value: free,
          onChanged: (v) => setState(() => free = v),
        ),
        FilledButton(onPressed: save, child: const Text('حفظ')),
        const SizedBox(height: 16),
        const Text('شرائح الإدارة', style: TextStyle(color: gold)),
        for (var i = 0; i < s.count; i++)
          Text(
              '${i > 0 && i == s.count - 1 ? 'أكتر من ${s.zones[(i - 1) * 3]}' : 'لحد ${s.zones[i * 3]}'} كم: ${s.zones[i * 3 + 1] == 0 ? 'مجاني' : money(s.zones[i * 3 + 1])}'),
        if (s.minOrder > 0) Text('الحد الأدنى للطلب: ${money(s.minOrder)}'),
      ],
    );
  }
}
