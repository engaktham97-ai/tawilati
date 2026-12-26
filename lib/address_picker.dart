import 'package:flutter/material.dart';

import 'places.dart';
import 'screens/map_pick.dart';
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

/// يختار المحافظة ثم المدينة من نفس القائمة.
Future<(String, String)?> pickPlace(BuildContext context) {
  String? governorate;
  var query = '';
  return showModalBottomSheet<(String, String)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: bg2,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, update) {
        final chosen = governorate;
        final q = query.trim();
        final all = chosen == null ? places.keys.toList() : places[chosen]!;
        final list = all.where((o) => o.contains(q)).toList();
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(sheet).height * 0.6,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    key: ValueKey(chosen),
                    decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, color: gold),
                        hintText: chosen == null
                            ? 'اختر المحافظة'
                            : '$chosen: اختر المدينة'),
                    onChanged: (v) => update(() => query = v),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      if (chosen != null && q.isNotEmpty && !all.contains(q))
                        ListTile(
                          leading: const Icon(Icons.add, color: gold),
                          title: Text('استخدم «$q»'),
                          onTap: () => Navigator.pop(sheet, (chosen, q)),
                        ),
                      for (final o in list)
                        ListTile(
                          dense: true,
                          title: Text(o),
                          onTap: () {
                            if (chosen == null) {
                              update(() {
                                governorate = o;
                                query = '';
                              });
                            } else {
                              Navigator.pop(sheet, (chosen, o));
                            }
                          },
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
}

/// بيفتح الخريطة على العنوان، وبيرجّع رابط الدبوس أو null إذا رجع بلا تأكيد.
Future<PickedPlace?> pinDelivery(BuildContext context,
    {required String governorate,
    required String area,
    required String detail,
    required String link,
    bool gps = true,
    bool current = false}) async {
  final town = '${area.replaceFirst('مدينة ', '')}، $governorate، سوريا';
  final text = detail.trim();
  final saved = Uri.tryParse(link)?.queryParameters['q']?.split(',');
  return Navigator.of(context).push<PickedPlace>(MaterialPageRoute(
      builder: (_) => MapPickPage(
          address: text.isEmpty ? null : '$text، $town',
          town: town,
          gps: gps,
          current: current,
          start: saved == null
              ? null
              : (double.parse(saved[0]), double.parse(saved[1])))));
}

/// خانة واحدة: المحافظة والمدينة ثم العنوان التفصيلي، وزر الموقع بطرفها.
class AddressField extends StatefulWidget {
  final String governorate;
  final String? area;
  final TextEditingController detail;
  final String link;
  final void Function(String governorate, String area) onPlace;
  final ValueChanged<String> onLink;
  const AddressField(
      {super.key,
      required this.governorate,
      required this.area,
      required this.detail,
      required this.link,
      required this.onPlace,
      required this.onLink});

  @override
  State<AddressField> createState() => _AddressFieldState();
}

class _AddressFieldState extends State<AddressField> {
  final focus = FocusNode();
  bool busy = false;
  String? problem;

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final picked = await pickPlace(context);
    if (picked == null || !mounted) return;
    if (picked.$1 != widget.governorate || picked.$2 != widget.area) {
      widget.onLink(''); // الدبوس القديم ما عاد يناسب
    }
    widget.onPlace(picked.$1, picked.$2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  /// الزبون بيحط الدبوس على مكان التوصيل. اللي كتبه ما بيتغيّر.
  Future<void> locate() async {
    final area = widget.area;
    if (area == null) {
      await pick();
      return;
    }
    setState(() {
      busy = true;
      problem = null;
    });
    final picked = await pinDelivery(context,
        governorate: widget.governorate,
        area: area,
        detail: widget.detail.text,
        link: widget.link);
    if (!mounted) return;
    if (picked != null) {
      widget.onLink('https://maps.google.com/?q=${picked.lat},${picked.lng}');
    }
    setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.area;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: widget.detail,
        focusNode: focus,
        readOnly: area == null,
        onTap: area == null ? pick : null,
        minLines: 1,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: area == null
              ? 'العنوان: اختر المحافظة'
              : '${widget.governorate}، $area',
          floatingLabelBehavior: area == null
              ? FloatingLabelBehavior.auto
              : FloatingLabelBehavior.always,
          hintText: 'اكتب العنوان التفصيلي',
          errorText: problem,
          helperText: widget.link.isEmpty ? null : 'تحدد مكان التوصيل على الخريطة ✓',
          prefixIcon: IconButton(
              onPressed: pick,
              icon: const Icon(Icons.location_on_outlined, color: gold)),
          suffixIcon: IconButton(
              tooltip: 'حدد مكان التوصيل عالخريطة',
              onPressed: busy ? null : locate,
              icon: Icon(
                  busy
                      ? Icons.hourglass_top
                      : widget.link.isEmpty
                          ? Icons.my_location
                          : Icons.check_circle,
                  color: gold)),
        ),
      ),
    );
  }
}

/// يستخرج رابط موقع من نص منسوخ من خرائط جوجل (رابط أو إحداثيات).
String? mapsLink(String text) {
  final url = RegExp(
          r'https://(?:maps\.app\.goo\.gl/|goo\.gl/maps/|(?:www\.)?google\.com/maps|maps\.google\.com/)\S*')
      .firstMatch(text);
  if (url != null) return url[0];
  final point = RegExp(r'(-?\d{1,2}\.\d{3,})\s*,\s*(-?\d{1,3}\.\d{3,})')
      .firstMatch(text);
  return point == null
      ? null
      : 'https://maps.google.com/?q=${point[1]},${point[2]}';
}
