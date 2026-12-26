import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../delivery.dart';
import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import 'map_pick.dart';

String _latin(String text) => text.trim().replaceAllMapped(
    RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');

/// صاحب المطعم بيحدد موقع الزبون، وبيشوف الطريق، وبيكتب الأجرة.
class LocateCustomerPage extends StatefulWidget {
  final Repository repo;
  final Order order;
  const LocateCustomerPage(
      {super.key, required this.repo, required this.order});

  @override
  State<LocateCustomerPage> createState() => _LocateCustomerPageState();
}

class _LocateCustomerPageState extends State<LocateCustomerPage> {
  final map = MapController();
  final search = TextEditingController();
  final km = TextEditingController();
  final fee = TextEditingController();
  late final (double, double)? shop = widget.repo.point(widget.order.venue);
  LatLng? pin;
  List<FoundPlace> results = [];
  RoadRoute? route;
  int asked = 0;
  bool searching = false;
  bool saving = false;
  String? note;

  Order get order => widget.order;

  @override
  void initState() {
    super.initState();
    search.text = '${order.address}، ${order.area.replaceAll(' - ', '، ')}';
    if (order.priced) fee.text = '${order.fee}';
    final saved = widget.repo.parseLink(order.location);
    if (saved != null) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => choose(LatLng(saved.$1, saved.$2)));
    } else {
      find();
    }
  }

  @override
  void dispose() {
    search.dispose();
    km.dispose();
    fee.dispose();
    super.dispose();
  }

  void _move(LatLng at, double zoom) {
    try {
      map.move(at, zoom);
    } catch (_) {}
  }

  Future<void> find() async {
    setState(() {
      searching = true;
      note = null;
    });
    var found = await findPlaces('${search.text.trim()}، سوريا');
    if (found.isEmpty) {
      // العنوان التفصيلي غالباً مو عالخريطة، فمنعرض البلدة
      await Future<void>.delayed(const Duration(seconds: 1));
      found = await findPlaces(
          '${order.area.replaceAll(' - ', '، ')}، سوريا');
      if (found.isNotEmpty) {
        note = 'ما لقينا العنوان، هاي البلدة. حرّك الدبوس للمكان الصح';
      }
    }
    if (!mounted) return;
    setState(() {
      searching = false;
      results = found;
      if (found.isEmpty) note = 'ما لقينا العنوان. اكبس على الخريطة يدوياً';
    });
    if (found.isNotEmpty) _move(LatLng(found[0].lat, found[0].lng), 14);
  }

  Future<void> choose(LatLng at) async {
    final from = shop;
    final number = ++asked;
    setState(() {
      pin = at;
      route = null;
      km.clear();
    });
    _move(at, 15);
    if (from == null) return;
    final found = await roadRoute(from, (at.latitude, at.longitude));
    if (!mounted || number != asked) return;
    setState(() {
      route = found;
      if (found != null) {
        km.text = found.km.toStringAsFixed(1);
      } else {
        note = 'ما قدرنا نحسب الطريق. افتحه بخرائط جوجل واكتب المسافة';
      }
    });
    final suggested = quote;
    if (suggested != null && fee.text.isEmpty) {
      fee.text = '${suggested.fee}';
    }
  }

  /// اقتراح الأجرة من شرائح الإدارة، حسب مسافة الطريق.
  Quote? get quote {
    final distance = double.tryParse(_latin(km.text));
    if (distance == null) return null;
    final s = widget.repo.delivery;
    return quoteFor(s, distance * 100 / s.roadPercent, order.subtotal,
        venueMax: widget.repo.venueMaxKm(order.venue),
        adjust: widget.repo.venueAdjust(order.venue),
        venueFree: widget.repo.venueFree(order.venue));
  }

  Future<void> save() async {
    final at = pin;
    final distance = double.tryParse(_latin(km.text));
    final price = int.tryParse(_latin(fee.text));
    String? problem;
    if (at == null) {
      problem = 'حدد موقع الزبون عالخريطة أولاً';
    } else if (distance == null || distance < 0) {
      problem = 'اكتب المسافة بالكيلومتر';
    } else if (price == null || price < 0) {
      problem = 'اكتب أجرة التوصيل (0 = مجاني)';
    }
    if (problem != null) {
      setState(() => note = problem);
      return;
    }
    setState(() => saving = true);
    final error = await widget.repo.offerFee(order,
        lat: at!.latitude,
        lng: at.longitude,
        km: distance!,
        minutes: route?.minutes ?? 0,
        fee: price!);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        saving = false;
        note = error;
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(price == 0
            ? 'انحفظ: التوصيل مجاني'
            : 'انبعتت الأجرة للزبون ليوافق عليها')));
    Navigator.of(context).pop();
  }

  Marker marker(LatLng at, IconData icon, Color color) => Marker(
        point: at,
        width: 44,
        height: 44,
        child: Icon(icon, size: 38, color: color),
      );

  @override
  Widget build(BuildContext context) {
    final from = shop;
    final at = pin;
    final here = from == null
        ? const LatLng(32.7530843, 36.3087409)
        : LatLng(from.$1, from.$2);
    final price = int.tryParse(_latin(fee.text));
    final suggested = quote;
    return Scaffold(
      appBar: AppBar(title: const Text('تحديد موقع التسليم')),
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.35,
            child: FlutterMap(
              mapController: map,
              options: MapOptions(
                initialCenter: here,
                initialZoom: 13,
                onTap: (_, point) => choose(point),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.bookingadvisor.tawilati',
                ),
                if (route != null)
                  PolylineLayer(polylines: [
                    Polyline(
                        points: [
                          for (final p in route!.points) LatLng(p.$1, p.$2)
                        ],
                        strokeWidth: 4,
                        color: Colors.blue),
                  ]),
                MarkerLayer(markers: [
                  if (from != null) marker(here, Icons.storefront, Colors.blue),
                  if (at != null) marker(at, Icons.location_on, gold),
                ]),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
          Text('العنوان: ${order.area} - ${order.address}'),
          if (from == null)
            const Text(
                'موقع المطعم مو محفوظ. احفظه من «مناطق التوصيل» أولاً',
                style: TextStyle(color: danger)),
          const SizedBox(height: 8),
          TextField(
            controller: search,
            decoration: InputDecoration(
              labelText: 'بحث عن العنوان',
              suffixIcon: IconButton(
                  onPressed: searching ? null : find,
                  icon: const Icon(Icons.search, color: gold)),
            ),
          ),
          if (searching) const LinearProgressIndicator(),
          for (final r in results)
            ListTile(
              dense: true,
              leading: const Icon(Icons.place, color: gold),
              title: Text(r.name, maxLines: 2),
              onTap: () => choose(LatLng(r.lat, r.lng)),
            ),
          if (note != null)
            Text(note!, style: const TextStyle(color: gold)),
          const Text('اكبس على الخريطة لتحريك الدبوس · © OpenStreetMap',
              style: TextStyle(color: muted, fontSize: 11)),
          if (route != null)
            Text(
                'مسافة الطريق ${route!.km.toStringAsFixed(1)} كم · حوالي ${route!.minutes} دقيقة'),
          if (at != null)
            TextButton.icon(
              onPressed: () => openLink(
                  context,
                  widget.repo
                      .routeLink(order, at.latitude, at.longitude)),
              icon: const Icon(Icons.map, color: gold),
              label: const Text('افتح الطريق بخرائط جوجل'),
            ),
          TextField(
            controller: km,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'المسافة (كم)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: fee,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
                labelText: 'أجرة التوصيل (0 = مجاني)',
                helperText: suggested == null
                    ? null
                    : 'المقترح حسب الإدارة: ${money(suggested.fee)}'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text('الطلب: ${money(order.subtotal)}'),
          if (price != null)
            Text('المجموع النهائي: ${money(order.subtotal + price)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: saving || from == null ? null : save,
            icon: const Icon(Icons.send),
            label: Text(saving ? 'عم نحفظ...' : 'احفظ وابعت الأجرة للزبون'),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
