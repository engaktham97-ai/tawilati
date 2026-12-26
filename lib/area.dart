import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// المحافظات اللي منوصّل عليها، وحدود كل وحدة.
class ServiceArea {
  static Map<String, List<List<LatLng>>> rings = {};

  static Future<void> load() async {
    if (rings.isNotEmpty) return;
    try {
      final data = jsonDecode(await rootBundle.loadString('assets/areas.json'))
          as Map<String, dynamic>;
      rings = {
        for (final e in data.entries)
          e.key: [
            for (final ring in e.value as List)
              [
                for (final p in ring as List)
                  LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble())
              ]
          ]
      };
    } catch (_) {}
  }

  static bool _inside(LatLng p, List<LatLng> ring) {
    var result = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i], b = ring[j];
      if ((a.latitude > p.latitude) != (b.latitude > p.latitude) &&
          p.longitude <
              (b.longitude - a.longitude) *
                      (p.latitude - a.latitude) /
                      (b.latitude - a.latitude) +
                  a.longitude) {
        result = !result;
      }
    }
    return result;
  }

  /// اسم المحافظة إذا النقطة ضمن منطقة الخدمة، وإلا null.
  /// إذا ملف الحدود ما انقرأ ما منوقف الطلبات.
  static String? of(LatLng p) {
    if (rings.isEmpty) return 'درعا';
    for (final e in rings.entries) {
      if (e.value.any((ring) => _inside(p, ring))) return e.key;
    }
    return null;
  }
}
