import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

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

/// إحداثيات عنوان مكتوب من خرائط OpenStreetMap، أو null إذا ما انعرف.
Future<(double, double)?> findPlace(String query) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(Uri.https(
        'nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': query,
      'countrycodes': 'sy',
      'limit': '1',
      'accept-language': 'ar',
    }));
    request.headers.set(HttpHeaders.userAgentHeader, 'RivoApp/1.0');
    final response = await request.close().timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(await response.transform(utf8.decoder).join());
    if (data is! List || data.isEmpty) return null;
    final lat = double.tryParse('${data.first['lat']}');
    final lng = double.tryParse('${data.first['lon']}');
    return lat == null || lng == null ? null : (lat, lng);
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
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
