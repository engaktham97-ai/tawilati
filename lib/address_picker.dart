import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'places.dart';
import 'theme.dart';

/// خانة اختيار من قائمة فيها بحث.
class PickField extends StatelessWidget {
  final String label;
  final String? value;
  final IconData icon;
  final List<String> options;
  final bool custom; // يقبل شي مو موجود بالقائمة
  final ValueChanged<String> onPicked;
  const PickField(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      required this.options,
      required this.onPicked,
      this.custom = false});

  Future<void> open(BuildContext context) async {
    var query = '';
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bg2,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, update) {
          final q = query.trim();
          final list = options.where((o) => o.contains(q)).toList();
          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheet).bottom),
            child: SizedBox(
              height: MediaQuery.sizeOf(sheet).height * 0.65,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, color: gold),
                          hintText: 'ابحث في $label'),
                      onChanged: (v) => update(() => query = v),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        if (custom && q.isNotEmpty && !options.contains(q))
                          ListTile(
                            leading: const Icon(Icons.add, color: gold),
                            title: Text('استخدم «$q»'),
                            onTap: () => Navigator.pop(sheet, q),
                          ),
                        for (final o in list)
                          ListTile(
                            title: Text(o),
                            trailing: o == value
                                ? const Icon(Icons.check, color: gold)
                                : null,
                            onTap: () => Navigator.pop(sheet, o),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (chosen != null) onPicked(chosen);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => open(context),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(icon, color: gold),
              suffixIcon: const Icon(Icons.expand_more, color: muted),
            ),
            child: Text(value ?? 'اختر',
                style: TextStyle(color: value == null ? muted : fg)),
          ),
        ),
      );
}

/// المحافظة ثم المنطقة أو القرية.
class PlacePicker extends StatelessWidget {
  final String governorate;
  final String? area;
  final void Function(String governorate, String? area) onChanged;
  const PlacePicker(
      {super.key,
      required this.governorate,
      required this.area,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          PickField(
            label: 'المحافظة',
            value: governorate,
            icon: Icons.map_outlined,
            options: places.keys.toList(),
            onPicked: (v) => onChanged(v, v == governorate ? area : null),
          ),
          PickField(
            label: 'المنطقة أو القرية',
            value: area,
            icon: Icons.location_on_outlined,
            options: places[governorate]!,
            custom: true,
            onPicked: (v) => onChanged(governorate, v),
          ),
        ],
      );
}

/// زر «شارك موقعي»: يرجع رابط الخريطة.
class ShareLocation extends StatefulWidget {
  final String link;
  final ValueChanged<String> onLink;
  const ShareLocation({super.key, required this.link, required this.onLink});

  @override
  State<ShareLocation> createState() => _ShareLocationState();
}

class _ShareLocationState extends State<ShareLocation> {
  bool busy = false;
  String? problem;

  Future<void> locate() async {
    setState(() {
      busy = true;
      problem = null;
    });
    String? failed;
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
        widget.onLink('https://maps.google.com/?q=${p.latitude},${p.longitude}');
      }
    } catch (_) {
      failed = 'ما قدرنا نحدد موقعك، اكتب العنوان بالتفصيل';
    }
    if (mounted) {
      setState(() {
        busy = false;
        problem = failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: busy ? null : locate,
            icon: Icon(
                widget.link.isEmpty ? Icons.my_location : Icons.check_circle,
                color: gold),
            label: Text(busy
                ? 'عم نحدد موقعك...'
                : widget.link.isEmpty
                    ? 'شارك موقعي (GPS)'
                    : 'انضاف موقعك'),
          ),
          if (problem != null)
            Text(problem!, style: const TextStyle(color: danger)),
        ],
      );
}
