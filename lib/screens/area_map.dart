import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../area.dart';
import '../share.dart';
import '../theme.dart';
import 'map_pick.dart';

/// مكان توصيل محدد.
typedef DeliverySpot = ({
  double lat,
  double lng,
  String governorate,
  String city,
  String name
});

/// موقع التلفون الحالي، أو رسالة خطأ.
Future<(LatLng?, String?)> currentSpot() async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      return (null, 'شغّل الموقع (GPS) وجرّب مرة تانية');
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return (null, 'لازم تسمح للتطبيق يعرف موقعك');
    }
    final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 30)));
    return (LatLng(p.latitude, p.longitude), null);
  } catch (_) {
    return (null, 'ما قدرنا نحدد موقعك، جرّب مرة تانية');
  }
}

Future<DeliverySpot> spotAt(LatLng at, String governorate) async {
  final info = await placeInfo(at.latitude, at.longitude);
  return (
    lat: at.latitude,
    lng: at.longitude,
    governorate: governorate,
    city: info.city,
    name: info.name
  );
}

/// خريطة بدبوس ثابت بالنص، ومناطق الخدمة ملونة بالبرتقالي.
class AreaMapPage extends StatefulWidget {
  const AreaMapPage({super.key});

  @override
  State<AreaMapPage> createState() => _AreaMapPageState();
}

class _AreaMapPageState extends State<AreaMapPage> {
  final map = MapController();
  LatLng center = const LatLng(33.05, 36.3);
  double zoom = 8.2;
  bool moved = false;
  bool busy = false;
  String? message;

  @override
  void initState() {
    super.initState();
    ServiceArea.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  String? get governorate => ServiceArea.of(center);

  // لازم يقرّب كفاية حتى يكون الدبوس على مكان محدد
  bool get close => zoom >= 13;

  Future<void> locate() async {
    setState(() {
      busy = true;
      message = null;
    });
    final (at, problem) = await currentSpot();
    if (!mounted) return;
    setState(() {
      busy = false;
      message = problem;
      if (at != null) {
        center = at;
        zoom = 17;
        moved = true;
        map.move(at, 17);
      }
    });
  }

  Future<void> confirm() async {
    final g = governorate;
    if (g == null) return;
    setState(() => busy = true);
    final spot = await spotAt(center, g);
    if (mounted) Navigator.of(context).pop<DeliverySpot>(spot);
  }

  @override
  Widget build(BuildContext context) {
    final g = governorate;
    final hint = message ??
        (!moved
            ? 'المناطق البرتقالية هي اللي منوصّل عليها. قرّب على مكانك'
            : g == null
                ? 'ما بنخدم هالمنطقة'
                : close
                    ? 'ضمن $g. حط الدبوس على مكان التوصيل'
                    : 'ضمن $g. قرّب أكتر');
    return Scaffold(
      appBar: AppBar(title: const Text('عنوان جديد')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: moved && g == null ? danger.withAlpha(30) : null,
            child: Text(hint,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: moved && g == null ? danger : fg,
                    fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: FlutterMap(
              mapController: map,
              options: MapOptions(
                initialCenter: center,
                initialZoom: zoom,
                maxZoom: 19,
                onTap: (_, point) {
                  final z = map.camera.zoom < 14 ? 14.0 : map.camera.zoom;
                  map.move(point, z);
                  setState(() {
                    center = point;
                    zoom = z;
                    moved = true;
                    message = null;
                  });
                },
                onPositionChanged: (camera, byHand) {
                  if (byHand) {
                    setState(() {
                      center = camera.center;
                      zoom = camera.zoom;
                      moved = true;
                      message = null;
                    });
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.bookingadvisor.tawilati',
                ),
                PolygonLayer(
                  polygons: [
                    for (final rings in ServiceArea.rings.values)
                      for (final ring in rings)
                        Polygon(
                          points: ring,
                          // لما يقرّب منخفف اللون حتى تبين الأسماء
                          color: gold.withAlpha(zoom < 12 ? 60 : 12),
                          borderColor: gold,
                          borderStrokeWidth: 2,
                        ),
                  ],
                ),
                const IgnorePointer(
                  child: Center(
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
                    child: Text('© OpenStreetMap · geoBoundaries',
                        style: TextStyle(fontSize: 10, color: Colors.black)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: busy ? null : locate,
        child: const Icon(Icons.my_location),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (moved && g != null)
                TextButton.icon(
                  onPressed: () => openLink(
                      context,
                      'https://www.google.com/maps/search/?api=1&query='
                      '${center.latitude},${center.longitude}'),
                  icon: const Icon(Icons.map),
                  label: const Text('شوف هالنقطة بخرائط جوجل'),
                ),
              FilledButton.icon(
                onPressed:
                    moved && g != null && close && !busy ? confirm : null,
                icon: const Icon(Icons.check),
                label: Text(busy ? 'لحظة...' : 'حفظ الموقع'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
