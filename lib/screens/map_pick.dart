import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../places.dart';
import '../theme.dart';

typedef PickedPlace = ({double lat, double lng, String name});

/// اسم المكان من خرائط OpenStreetMap، أو فارغ إذا ما في إنترنت.
Future<String> placeName(double lat, double lng) async {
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
    if (response.statusCode != 200) return '';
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
    return parts.isEmpty ? '${data['display_name'] ?? ''}' : parts.join('، ');
  } catch (_) {
    return '';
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

/// رموز المحافظات بخرائط OpenStreetMap.
const Map<String, String> _governorates = {
  'SY-DI': 'دمشق',
  'SY-RD': 'ريف دمشق',
  'SY-DR': 'درعا',
  'SY-SU': 'السويداء',
  'SY-QU': 'القنيطرة',
  'SY-HI': 'حمص',
  'SY-HM': 'حماة',
  'SY-HL': 'حلب',
  'SY-ID': 'إدلب',
  'SY-LA': 'اللاذقية',
  'SY-TA': 'طرطوس',
  'SY-DY': 'دير الزور',
  'SY-RA': 'الرقة',
  'SY-HA': 'الحسكة',
};

typedef CurrentAddress = ({String governorate, String area, String detail});

String _plain(String text) => text
    .trim()
    .replaceAll(RegExp('[\u064B-\u0652]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceFirst(RegExp('^(حي|بلده|قريه|ناحيه) '), '')
    .replaceFirst(RegExp('^ال'), '');

/// المحافظة والمنطقة والعنوان التفصيلي لنقطة عالخريطة، أو null إذا ما انعرفوا.
Future<CurrentAddress?> addressAt(double lat, double lng) async {
  final data = await _getJson(
      Uri.https('nominatim.openstreetmap.org', '/reverse', {
    'format': 'jsonv2',
    'lat': '$lat',
    'lon': '$lng',
    'zoom': '18',
    'accept-language': 'ar',
  }));
  if (data is! Map || data['address'] is! Map) return null;
  final a = data['address'] as Map;

  var governorate = _governorates['${a['ISO3166-2-lvl4']}'];
  if (governorate == null) {
    final state = '${a['state'] ?? ''}'.replaceFirst('محافظة ', '');
    if (places.containsKey(state)) governorate = state;
  }
  if (governorate == null) return null;

  final names = [
    for (final key in const [
      'neighbourhood',
      'quarter',
      'suburb',
      'city_district',
      'village',
      'town',
      'city'
    ])
      if (a[key] != null) '${a[key]}'
  ];
  // منفضّل اسم موجود بقائمة التطبيق، بالمطابقة التامة ثم ببداية الاسم
  String? area;
  final known = places[governorate]!;
  for (final exact in const [true, false]) {
    for (final name in names) {
      final n = _plain(name);
      for (final k in known) {
        final p = _plain(k);
        if (exact ? n == p : n.startsWith('$p ')) {
          area ??= k;
        }
      }
    }
  }
  if (area == null && '${a['city'] ?? a['town']}' == governorate) {
    final centre = 'مدينة $governorate';
    if (known.contains(centre)) area = centre;
  }
  area ??= names.isEmpty ? null : names.first;
  if (area == null) return null;

  final detail = <String>{
    for (final key in const ['road', 'neighbourhood', 'quarter'])
      if (a[key] != null && _plain('${a[key]}') != _plain(area)) '${a[key]}'
  };
  return (governorate: governorate, area: area, detail: detail.join('، '));
}

/// خريطة بتفرجي الزبون وين هو، وبيأكد أو بيصحح المكان.
class MapPickPage extends StatefulWidget {
  const MapPickPage({super.key});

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
        status = 'هاد موقعك. إذا مو دقيق اكبس على المكان الصح';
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
        appBar: AppBar(title: const Text('حدد موقعك')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(status, textAlign: TextAlign.center),
            ),
            Expanded(
              child: FlutterMap(
                mapController: map,
                options: MapOptions(
                  initialCenter: const LatLng(32.7530843, 36.3087409),
                  initialZoom: 13,
                  onTap: (_, point) => setState(() => chosen = point),
                  onMapReady: () {
                    ready = true;
                    find();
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
                      if (chosen != null)
                        pin(chosen!, Icons.location_on, gold),
                    ],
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
        floatingActionButton: FloatingActionButton.small(
          onPressed: find,
          child: const Icon(Icons.my_location),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: chosen == null || saving ? null : confirm,
              icon: const Icon(Icons.check),
              label: Text(saving ? 'عم نحفظ...' : 'تأكيد، هاد موقعي'),
            ),
          ),
        ),
      );
}
