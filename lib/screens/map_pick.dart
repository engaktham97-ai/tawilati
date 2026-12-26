import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';

typedef PickedPlace = ({double lat, double lng, String name});

/// اسم المكان من خرائط OpenStreetMap، أو فارغ إذا ما في إنترنت.
Future<String> placeName(double lat, double lng) async =>
    (await placeInfo(lat, lng)).name;

/// اسم المكان واسم البلدة لحالها.
Future<({String name, String city})> placeInfo(double lat, double lng) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(Uri.https(
        'nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': '$lat',
      'lon': '$lng',
      'zoom': '17',
      'accept-language': 'ar',
    }));
    request.headers.set(HttpHeaders.userAgentHeader, 'RivoApp/1.0');
    final response = await request.close().timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return (name: '', city: '');
    final data = jsonDecode(await response.transform(utf8.decoder).join());
    final a = data['address'] as Map? ?? const {};
    final parts = <String>{
      for (final key in const [
        'road',
        'neighbourhood',
        'suburb',
        'village',
        'town',
        'city',
        'state'
      ])
        if (a[key] != null) '${a[key]}'
    };
    final city = '${a['village'] ?? a['town'] ?? a['city'] ?? a['suburb'] ?? ''}';
    return (
      name: parts.isEmpty
          ? '${data['display_name'] ?? ''}'
          : parts.join('، '),
      city: city
    );
  } catch (_) {
    return (name: '', city: '');
  } finally {
    client.close(force: true);
  }
}

typedef FoundPlace = ({double lat, double lng, String name});
typedef RoadRoute = ({double km, int minutes, List<(double, double)> points});

Future<dynamic> _getJson(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(uri);
    request.headers.set(HttpHeaders.userAgentHeader, 'RivoApp/1.0');
    final response = await request.close().timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    return jsonDecode(await response.transform(utf8.decoder).join());
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// أماكن محتملة لعنوان مكتوب، من خرائط OpenStreetMap.
Future<List<FoundPlace>> findPlaces(String query) async {
  final data = await _getJson(
      Uri.https('nominatim.openstreetmap.org', '/search', {
    'format': 'jsonv2',
    'q': query,
    'countrycodes': 'sy',
    'limit': '5',
    'accept-language': 'ar',
  }));
  if (data is! List) return [];
  return [
    for (final p in data)
      if (double.tryParse('${p['lat']}') != null &&
          double.tryParse('${p['lon']}') != null)
        (
          lat: double.parse('${p['lat']}'),
          lng: double.parse('${p['lon']}'),
          name: '${p['display_name']}'
        )
  ];
}

/// طريق السيارة من خدمة OSRM المجانية، أو null إذا ما ردّت.
Future<RoadRoute?> roadRoute((double, double) from, (double, double) to) async {
  final data = await _getJson(Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/${from.$2},${from.$1};${to.$2},${to.$1}',
      {'overview': 'full', 'geometries': 'geojson'}));
  try {
    final r = data['routes'][0];
    return (
      km: (r['distance'] as num) / 1000,
      minutes: ((r['duration'] as num) / 60).round(),
      points: [
        for (final c in r['geometry']['coordinates'] as List)
          ((c[1] as num).toDouble(), (c[0] as num).toDouble())
      ]
    );
  } catch (_) {
    return null;
  }
}

/// خريطة بتفرجي الزبون وين هو، وبيأكد أو بيصحح المكان.
class MapPickPage extends StatefulWidget {
  /// لطلب التوصيل: الخريطة بتفتح على العنوان المكتوب، مو على مكان الزبون.
  final String? address;
  final String? town;
  final (double, double)? start;
  final bool gps; // لشخص تاني: بلا موقع صاحب الحساب
  final bool current; // افتح على موقعي الحالي
  const MapPickPage(
      {super.key,
      this.address,
      this.town,
      this.start,
      this.gps = true,
      this.current = false});

  @override
  State<MapPickPage> createState() => _MapPickPageState();
}

class _MapPickPageState extends State<MapPickPage> {
  final map = MapController();
  bool ready = false;
  LatLng? me;
  LatLng? chosen;
  String status = 'عم ندوّر على موقعك...';
  bool saving = false;

  bool get delivery => widget.town != null;

  Future<void> showAddress() async {
    if (widget.current) return find();
    final saved = widget.start;
    if (saved != null) {
      final at = LatLng(saved.$1, saved.$2);
      setState(() {
        chosen = at;
        status = 'هاد مكان التوصيل. حرّك الخريطة لتغيّره';
      });
      map.move(at, 17);
      return;
    }
    setState(() => status = 'عم ندوّر على العنوان...');
    var found = widget.address == null
        ? <FoundPlace>[]
        : await findPlaces(widget.address!);
    if (found.isEmpty) {
      await Future<void>.delayed(const Duration(seconds: 1));
      found = await findPlaces(widget.town!);
    }
    if (!mounted) return;
    setState(() => status = 'حرّك الخريطة ليصير الدبوس على مكان التوصيل');
    if (found.isNotEmpty && chosen == null) {
      map.move(LatLng(found[0].lat, found[0].lng), 15);
    }
  }

  List<FoundPlace> results = [];

  Future<void> search(String query) async {
    if (query.trim().isEmpty) return;
    final found = await findPlaces('${query.trim()}، سوريا');
    if (!mounted) return;
    setState(() {
      results = found;
      if (found.isEmpty) status = 'ما لقينا شي. حرّك الخريطة يدوياً';
    });
  }

  Future<void> find() async {
    setState(() => status = 'عم ندوّر على موقعك...');
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw 'permission';
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20)));
      if (!mounted) return;
      final here = LatLng(p.latitude, p.longitude);
      setState(() {
        me = chosen = here;
        status = delivery
            ? 'هاد مكانك هلأ. إذا التوصيل لغير مكان حرّك الخريطة'
            : 'هاد موقعك. إذا مو دقيق اكبس على المكان الصح';
      });
      if (ready) map.move(here, 17);
    } catch (_) {
      if (mounted) {
        setState(() => status =
            'ما قدرنا نحدد موقعك. شغّل GPS واسمح للتطبيق، أو اكبس على مكانك بالخريطة');
      }
    }
  }

  Future<void> confirm() async {
    final point = chosen!;
    setState(() => saving = true);
    final name = await placeName(point.latitude, point.longitude);
    if (!mounted) return;
    Navigator.of(context).pop<PickedPlace>(
        (lat: point.latitude, lng: point.longitude, name: name));
  }

  Marker pin(LatLng at, IconData icon, Color color) => Marker(
        point: at,
        width: 44,
        height: 44,
        child: Icon(icon, size: 40, color: color),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(delivery ? 'حدد مكان التوصيل' : 'حدد موقعك')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(status, textAlign: TextAlign.center),
            ),
            if (delivery) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onSubmitted: search,
                  decoration: const InputDecoration(
                      hintText: 'ابحث عن مكان أو بلدة',
                      prefixIcon: Icon(Icons.search, color: gold)),
                ),
              ),
              for (final r in results.take(3))
                ListTile(
                  dense: true,
                  title: Text(r.name, maxLines: 1),
                  onTap: () {
                    map.move(LatLng(r.lat, r.lng), 16);
                    setState(() => results = []);
                  },
                ),
            ],
            Expanded(
              child: FlutterMap(
                mapController: map,
                options: MapOptions(
                  initialCenter: const LatLng(32.7530843, 36.3087409),
                  initialZoom: 13,
                  onTap: (_, point) {
                    setState(() => chosen = point);
                    if (delivery) map.move(point, map.camera.zoom);
                  },
                  // بالتوصيل: الدبوس ثابت بالنص والخريطة بتتحرك تحته
                  onPositionChanged: (camera, byHand) {
                    if (delivery && byHand) {
                      setState(() => chosen = camera.center);
                    }
                  },
                  onMapReady: () {
                    ready = true;
                    delivery ? showAddress() : find();
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.bookingadvisor.tawilati',
                  ),
                  MarkerLayer(
                    markers: [
                      if (me != null && me != chosen)
                        pin(me!, Icons.my_location, Colors.blue),
                      if (chosen != null && !delivery)
                        pin(chosen!, Icons.location_on, gold),
                    ],
                  ),
                  if (delivery)
                    const IgnorePointer(
                      child: Center(
                        // منرفعه نص طوله ليصير راسه على نقطة النص
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 44),
                          child: Icon(Icons.location_on, size: 48, color: gold),
                        ),
                      ),
                    ),
                  const Align(
                    alignment: Alignment.bottomLeft,
                    child: ColoredBox(
                      color: Colors.white70,
                      child: Text('© OpenStreetMap',
                          style: TextStyle(fontSize: 10, color: Colors.black)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: !widget.gps
            ? null
            : delivery
            ? FloatingActionButton.extended(
                onPressed: find,
                icon: const Icon(Icons.my_location),
                label: const Text('التوصيل لمكاني الحالي'),
              )
            : FloatingActionButton.small(
                onPressed: find,
                child: const Icon(Icons.my_location),
              ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: chosen == null || saving ? null : confirm,
              icon: const Icon(Icons.check),
              label: Text(saving
                  ? 'عم نحفظ...'
                  : delivery
                      ? 'تأكيد مكان التوصيل'
                      : 'تأكيد، هاد موقعي'),
            ),
          ),
        ),
      );
}
