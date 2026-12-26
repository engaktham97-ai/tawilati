import 'package:flutter/material.dart';

import '../models.dart';
import '../payment.dart';
import '../photos.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_page.dart';
import 'role_screens.dart';

class MenuEditor extends StatefulWidget {
  final Repository repo;
  final Venue? initial;
  const MenuEditor({super.key, required this.repo, this.initial});

  @override
  State<MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<MenuEditor> {
  late Venue venue = widget.initial ?? widget.repo.managedVenues.first;
  String search = '';

  void report(String? error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? 'انحفظ')));
  }

  Future<String?> ask(String title, {TextInputType? keyboard}) {
    var text = '';
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          keyboardType: keyboard,
          onChanged: (v) => text = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  /// يقبل الأرقام العربية أيضاً.
  int? parse(String text) {
    var value = text;
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
    }
    return int.tryParse(value);
  }

  Future<void> editPrice(MenuItem item) async {
    final text = await ask('سعر ${item.name} (ل.س)',
        keyboard: TextInputType.number);
    if (text == null) return;
    final price = parse(text);
    if (price == null || price < 0) return report('اكتب رقم صحيح');
    report(await widget.repo.setPrice(venue, item.name, price));
  }

  Future<void> addSection() async {
    final name = await ask('اسم القسم (مثلاً: شرقي، غربي، شاورما)');
    if (name == null || name.isEmpty) return;
    report(await widget.repo.addSection(venue, name));
  }

  Future<void> removeSection(String section) async {
    final yes = await confirm('حذف قسم «$section» وكل أصنافه؟');
    if (yes) report(await widget.repo.removeSection(venue, section));
  }

  Future<bool> confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('رجوع')),
            FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('احذف')),
          ],
        ),
      ) ??
      false;

  /// صنف جديد بقسمه وسعره.
  Future<void> addItem(String section) async {
    var name = '', price = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('صنف جديد بقسم $section'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                autofocus: true,
                onChanged: (v) => name = v,
                decoration: const InputDecoration(labelText: 'اسم الصنف')),
            TextField(
                onChanged: (v) => price = v,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'السعر (ل.س)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('إضافة')),
        ],
      ),
    );
    if (ok != true || name.trim().isEmpty) return;
    final value = price.trim().isEmpty ? 0 : parse(price.trim());
    if (value == null || value < 0) return report('اكتب سعر صحيح');
    report(await widget.repo.addItem(venue, name.trim(), section, value));
  }

  Future<void> editHours({bool friday = false}) async {
    final from = await ask('بيفتح الساعة (0 - 23)',
        keyboard: TextInputType.number);
    if (from == null) return;
    final to = await ask('بيسكّر الساعة (0 - 23)',
        keyboard: TextInputType.number);
    if (to == null) return;
    final open = parse(from);
    final close = parse(to);
    bool valid(int? h) => h != null && h >= 0 && h <= 23;
    if (!valid(open) || !valid(close)) return report('اكتب ساعة من 0 لـ 23');
    report(friday
        ? await widget.repo.setFridayHours(venue, open!, close!)
        : await widget.repo.setHours(venue, open!, close!));
  }

  Future<void> editAbout() async {
    final text = await ask('وصف المحل');
    if (text == null) return;
    report(await widget.repo.setAbout(venue, text));
  }

  Future<void> addOffer() async {
    final title = await ask('اسم العرض');
    if (title == null || title.isEmpty) return;
    final details = await ask('شو فيه العرض؟');
    if (details == null) return;
    final price = await ask('سعر العرض (ل.س)', keyboard: TextInputType.number);
    if (price == null) return;
    final old =
        await ask('السعر قبل العرض (ل.س)', keyboard: TextInputType.number);
    if (old == null) return;
    final p = parse(price);
    final o = parse(old);
    if (p == null || o == null || p <= 0 || o < p) {
      return report('تأكد من السعرين');
    }
    report(await widget.repo
        .addOffer(venue, title.replaceAll('.', ' '), details, p, o));
  }

  Future<void> addQr() async {
    final message = await uploadPhoto(qrId(venue.name), venue.name);
    if (message != null) report(message);
  }

  Future<void> addPhoto([String? item]) async {
    final message =
        await uploadPhoto(photoId(venue.name, item), venue.name);
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.repo
        .menuOf(venue)
        .where((i) => i.name.contains(search.trim()))
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButton<Venue>(
          value: venue,
          isExpanded: true,
          items: [
            for (final v in widget.repo.managedVenues)
              DropdownMenuItem(value: v, child: Text(v.name)),
          ],
          onChanged: (v) => setState(() => venue = v!),
        ),
        if (widget.repo.isAdmin)
          OutlinedButton.icon(
            onPressed: () => openRole(context, widget.repo, 'معلومات المحل',
                (_) => VenueForm(
                    repo: widget.repo, type: venue.type, edit: venue)),
            icon: const Icon(Icons.info_outline, color: gold),
            label: const Text('الاسم والرقم والعنوان والتوصيل'),
          ),
        TextField(
          decoration: const InputDecoration(hintText: 'دوّر على صنف'),
          onChanged: (v) => setState(() => search = v),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: addPhoto,
          icon: const Icon(Icons.add_a_photo, color: gold),
          label: const Text('صورة المحل'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: editAbout,
          icon: const Icon(Icons.description, color: gold),
          label: const Text('وصف المحل'),
        ),
        const SizedBox(height: 8),
        const Text('الخدمات (اكبس على يلي موجود عندك)'),
        Wrap(
          spacing: 8,
          children: [
            for (final s in serviceIcons.keys)
              FilterChip(
                label: Text(s),
                selected: widget.repo.servicesOf(venue).contains(s),
                selectedColor: brand,
                onSelected: (on) async {
                  final list = widget.repo.servicesOf(venue);
                  on ? list.add(s) : list.remove(s);
                  report(await widget.repo.setServices(venue, list));
                  if (mounted) setState(() {});
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: addOffer,
          icon: const Icon(Icons.local_offer, color: gold),
          label: const Text('إضافة عرض'),
        ),
        for (final o in widget.repo.offersOf(venue))
          ListTile(
            title: Text(o.title),
            subtitle: Text('${money(o.price)} بدل ${money(o.oldPrice)}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async =>
                  report(await widget.repo.removeOffer(venue, o.title)),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: addQr,
          icon: const Icon(Icons.qr_code, color: gold),
          label: const Text('رفع رمز شام كاش (QR)'),
        ),
        SizedBox(
          height: 160,
          child: Photo(qrId(venue.name),
              fit: BoxFit.contain, fallback: const SizedBox()),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final code = await ask('رقم أو رمز حساب شام كاش');
            if (code == null) return;
            report(await widget.repo.setShamCashCode(venue, code));
          },
          icon: const Icon(Icons.numbers, color: gold),
          label: const Text('رقم حساب شام كاش (اختياري)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async =>
              report(await widget.repo.saveVenueLocation(venue)),
          icon: const Icon(Icons.add_location_alt, color: gold),
          label: const Text('أنا بالمحل هلق: احفظ موقعه'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => editHours(),
          icon: const Icon(Icons.schedule, color: gold),
          label: Text(widget.repo.workingHours(venue) == null
              ? 'أوقات الدوام'
              : 'الدوام: ${widget.repo.workingHours(venue)![0]}:00 - ${widget.repo.workingHours(venue)![1]}:00'),
        ),
        OutlinedButton.icon(
          onPressed: () => editHours(friday: true),
          icon: const Icon(Icons.schedule, color: gold),
          label: const Text('دوام يوم الجمعة'),
        ),
        const Text('اكبس على الصنف لتغيّر سعره. الزر يعني متوفر أو خلص.',
            style: TextStyle(color: muted, fontSize: 12)),
        const Divider(height: 24),
        const Text('المنيو وأقسامه',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: addSection,
          icon: const Icon(Icons.create_new_folder),
          label: const Text('إضافة قسم'),
        ),
        for (final section in widget.repo.sectionsOf(venue)) ...[
          Row(children: [
            Expanded(
                child: Text(section,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
            TextButton.icon(
              onPressed: () => addItem(section),
              icon: const Icon(Icons.add, color: gold),
              label: const Text('صنف'),
            ),
            IconButton(
              tooltip: 'حذف القسم',
              onPressed: () => removeSection(section),
              icon: const Icon(Icons.delete_outline),
            ),
          ]),
          for (final i in items.where((i) => i.category == section))
          SwitchListTile(
            secondary: IconButton(
              tooltip: 'صورة الصنف',
              icon: const Icon(Icons.add_a_photo_outlined, color: gold),
              onPressed: () => addPhoto(i.name),
            ),
            subtitle: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () async {
                  if (await confirm('حذف «${i.name}»؟')) {
                    report(await widget.repo.removeItem(venue, i.name));
                  }
                },
                child: const Text('حذف الصنف',
                    style: TextStyle(color: danger, fontSize: 12)),
              ),
            ),
            title: InkWell(
              onTap: () => editPrice(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    '${i.name}\n${i.price == 0 ? 'أضف السعر' : money(i.price)}'),
              ),
            ),
            value: i.available,
            onChanged: (on) async =>
                report(await widget.repo.setSoldOut(venue, i.name, !on)),
          ),
        ],
      ],
    );
  }
}

/// مفاتيح سريعة لصاحب المحل: أي صنف بيطفيه بيختفي من المنيو عند الزبون.
class AvailabilityScreen extends StatefulWidget {
  final Repository repo;
  const AvailabilityScreen({super.key, required this.repo});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  late Venue venue = widget.repo.managedVenues.first;
  String search = '';

  @override
  Widget build(BuildContext context) {
    final menu = widget.repo.menuOf(venue);
    final off = menu.where((i) => !i.available).length;
    final items = menu.where((i) => i.name.contains(search.trim())).toList()
      // المطفي فوق ليرجع يشغّله بسهولة
      ..sort((a, b) => (a.available ? 1 : 0) - (b.available ? 1 : 0));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.repo.managedVenues.length > 1)
          DropdownButton<Venue>(
            value: venue,
            isExpanded: true,
            items: [
              for (final v in widget.repo.managedVenues)
                DropdownMenuItem(value: v, child: Text(v.name)),
            ],
            onChanged: (v) => setState(() => venue = v!),
          ),
        TextField(
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search), hintText: 'دوّر على صنف'),
          onChanged: (v) => setState(() => search = v),
        ),
        const SizedBox(height: 8),
        Text(
            off == 0
                ? 'كل الأصناف ظاهرة للزبون. اطفي يلي خلص.'
                : '$off صنف مخفي عن الزبون',
            style: const TextStyle(color: muted)),
        for (final i in items)
          SwitchListTile(
            title: Text(i.name),
            subtitle: Text(i.available ? i.category : 'خلص · مخفي'),
            value: i.available,
            onChanged: (on) async {
              final error = await widget.repo.setSoldOut(venue, i.name, !on);
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error)));
              }
            },
          ),
      ],
    );
  }
}
