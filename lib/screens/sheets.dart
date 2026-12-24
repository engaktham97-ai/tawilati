import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../anim.dart';
import '../models.dart';
import '../invoice.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../widgets.dart';

const _errorStyle = TextStyle(color: Color(0xFFB3261E));

class Receipt extends StatelessWidget {
  final Request request;
  const Receipt(this.request, {super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Offset>(
        tween: Tween(begin: const Offset(0, 0.4), end: Offset.zero),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, offset, child) =>
            FractionalTranslation(translation: offset, child: child),
        child: Stack(
          children: [
            paper(context),
            const Positioned.fill(child: Confetti()),
          ],
        ),
      );

  Widget paper(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CheckMark(),
          const SizedBox(height: 12),
          Text('${request.title} رقم ${request.number}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const Divider(color: line),
          DetailRows([
            ['المكان', request.venue.name],
            ['الاسم', request.name],
            ['الهاتف', request.phone],
            ...request.details,
            if (request.note.isNotEmpty) ['ملاحظة', request.note],
          ]),
          const Divider(color: line),
          Text(request.status.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: gold)),
          InvoiceButtons(request),
          const SizedBox(height: 12),
          if (request.venue.phone.isNotEmpty) ...[
            OutlinedButton.icon(
              onPressed: () => openWhatsApp(
                  context, requestText(request), request.venue.phone),
              icon: const Icon(Icons.chat, color: gold),
              label: const Text('ابعت للمكان على واتساب'),
            ),
            const SizedBox(height: 8),
          ],
          if (request is Booking) ...[
            OutlinedButton.icon(
              onPressed: () => openWhatsApp(context, requestText(request)),
              icon: const Icon(Icons.group_add, color: gold),
              label: const Text('ادعُ أصحابك'),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.thumb_up),
            label: const Text('تمام'),
          ),
        ],
      );
}

Widget sheetBody(BuildContext context, Widget child) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    );

Widget field(TextEditingController controller, String label,
        {TextInputType? keyboard}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
      ),
    );

class BookingSheet extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  final int? initialHour;
  final String? extra; // إضافة مختارة مسبقاً
  const BookingSheet(
      {super.key,
      required this.repo,
      required this.venue,
      this.initialHour,
      this.extra});

  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  late final name = TextEditingController(text: widget.repo.user?.name);
  late final phone = TextEditingController(text: widget.repo.user?.phone);
  final note = TextEditingController();
  late DateTime date = widget.repo.date;
  late int hour = widget.initialHour ?? widget.repo.hour;
  late int guests = widget.repo.guests;
  String occasion = 'عادي';
  late final Set<String> extras = {if (widget.extra != null) widget.extra!};
  TableSpot? table;
  String? error;
  int attempts = 0;
  bool sending = false;
  Booking? done;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    note.dispose();
    super.dispose();
  }

  DateTime get time => DateTime(date.year, date.month, date.day, hour);

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() {
        date = picked;
        table = null;
      });
    }
  }

  Future<void> submit() async {
    final chosen = table;
    String? problem;
    if (name.text.trim().isEmpty || phone.text.trim().length < 9) {
      problem = 'اكتب الاسم ورقم هاتف صحيح';
    } else if (!time.isAfter(DateTime.now())) {
      problem = 'اختر وقتاً قادماً';
    } else if (!widget.repo.isOpenAt(widget.venue, hour)) {
      problem = 'المكان مسكّر بهالساعة';
    } else if (!widget.repo.accepting(widget.venue)) {
      problem = 'المكان موقّف الحجوزات هلق';
    } else if (chosen == null) {
      problem = 'اختر طاولة';
    }
    if (problem != null || chosen == null) {
      setState(() {
        error = problem;
        attempts++;
      });
      return;
    }
    final booking = Booking(
      number: widget.repo.nextNumber,
      venue: widget.venue,
      name: name.text.trim(),
      phone: phone.text.trim(),
      note: note.text.trim(),
      time: time,
      guests: guests,
      table: chosen,
      occasion: [occasion, ...extras].join(' + '),
    );
    setState(() {
      sending = true;
      error = null;
    });
    final failure = await widget.repo.add(booking);
    if (!mounted) return;
    setState(() {
      sending = false;
      error = failure;
      if (failure == null) done = booking;
    });
  }

  Widget form() {
    final free = widget.venue.tables
        .where((t) => t.seats >= guests)
        .where((t) => !widget.repo.isTaken(widget.venue, t, time))
        .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('حجز في ${widget.venue.name}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        field(name, 'الاسم'),
        field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
        OutlinedButton(
            onPressed: pickDate, child: Text('التاريخ: ${formatDate(date)}')),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final h in Repository.hours
                .where((h) => widget.repo.isOpenAt(widget.venue, h)))
              ChoiceChip(
                label: Text('$h:00'),
                selected: hour == h,
                selectedColor: brand,
                onSelected: (_) => setState(() {
                  hour = h;
                  table = null;
                }),
              ),
          ],
        ),
        Row(
          children: [
            const Text('عدد الأشخاص'),
            IconButton(
              onPressed: guests > 1
                  ? () => setState(() {
                        guests--;
                        table = null;
                      })
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$guests'),
            IconButton(
              onPressed: guests < widget.venue.tables.fold<int>(0, (m, t) => t.seats > m ? t.seats : m)
                  ? () => setState(() {
                        guests++;
                        table = null;
                      })
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        const Text('الطاولات المتاحة'),
        if (free.isEmpty) const Text('لا توجد طاولة متاحة بهذا الوقت'),
        const SizedBox(height: 8),
        TableMap(
          tables: widget.venue.tables,
          free: free,
          selected: table,
          onPick: (t) => setState(() => table = t),
        ),
        const SizedBox(height: 12),
        const Text('المناسبة'),
        Wrap(
          spacing: 8,
          children: [
            for (final o in const ['عادي', 'عيد ميلاد', 'عائلية', 'عمل'])
              ChoiceChip(
                label: Text(o),
                selected: occasion == o,
                selectedColor: brand,
                onSelected: (_) => setState(() => occasion = o),
              ),
          ],
        ),
        if (widget.repo.giftsOn(widget.venue)) ...[
          const SizedBox(height: 8),
          const Text('إضافة احتفالية (المكان بيأكدلك السعر)'),
          Wrap(
            spacing: 8,
            children: [
              for (final e in const ['باقة ورد', 'قالب كيك', 'تزيين الطاولة'])
                FilterChip(
                  label: Text(e),
                  selected: extras.contains(e),
                  selectedColor: brand,
                  onSelected: (on) => setState(
                      () => on ? extras.add(e) : extras.remove(e)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        field(note, 'ملاحظة (اختياري)'),
        if (error != null) Text(error!, style: _errorStyle),
        Shake(
          trigger: attempts,
          child: FilledButton.icon(
              onPressed: sending ? null : submit,
              icon: const Icon(Icons.event_available),
              label: Text(sending ? 'عم نرسل...' : 'أرسل طلب الحجز')),
        ),
        if (sending) const CoffeeLoader(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = done;
    return sheetBody(context, booking == null ? form() : Receipt(booking));
  }
}

class OrderSheet extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  final List<OrderLine> lines;
  final VoidCallback onSent;
  const OrderSheet({
    super.key,
    required this.repo,
    required this.venue,
    required this.lines,
    required this.onSent,
  });

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  late final name = TextEditingController(text: widget.repo.user?.name);
  late final phone = TextEditingController(text: widget.repo.user?.phone);
  final address = TextEditingController();
  final note = TextEditingController();
  final reference = TextEditingController();
  late final notes = [
    for (final l in widget.lines) TextEditingController(text: l.note)
  ];
  bool shamCash = false;
  String location = '';
  bool locating = false;
  late String? area = widget.venue.deliveryFees.containsKey(widget.repo.homeArea)
      ? widget.repo.homeArea
      : null;
  String? error;
  int attempts = 0;
  bool sending = false;
  Order? done;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    reference.dispose();
    for (final c in notes) {
      c.dispose();
    }
    note.dispose();
    super.dispose();
  }

  Future<void> locate() async {
    setState(() => locating = true);
    String? problem;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        problem = 'شغّل الموقع (GPS) وجرّب مرة تانية';
      } else if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        problem = 'لازم تسمح للتطبيق يعرف موقعك';
      } else {
        final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 30)));
        location = 'https://maps.google.com/?q=${p.latitude},${p.longitude}';
      }
    } catch (_) {
      problem = 'ما قدرنا نحدد موقعك، اكتب العنوان بالتفصيل';
    }
    if (!mounted) return;
    setState(() {
      locating = false;
      error = problem;
    });
  }

  Future<void> submit() async {
    final chosen = area;
    if (name.text.trim().isEmpty ||
        phone.text.trim().length < 9 ||
        address.text.trim().isEmpty ||
        chosen == null) {
      setState(() {
        error = 'عبّي الاسم والهاتف والمنطقة والعنوان';
        attempts++;
      });
      return;
    }
    if (shamCash && reference.text.trim().isEmpty) {
      setState(() {
        error = 'اكتب رقم عملية التحويل';
        attempts++;
      });
      return;
    }
    final order = Order(
      number: widget.repo.nextNumber,
      venue: widget.venue,
      name: name.text.trim(),
      phone: phone.text.trim(),
      note: note.text.trim(),
      lines: [
        for (var i = 0; i < widget.lines.length; i++)
          OrderLine(widget.lines[i].name, widget.lines[i].price,
              widget.lines[i].quantity, notes[i].text.trim()),
      ],
      area: chosen,
      address: address.text.trim(),
      fee: widget.venue.deliveryFees[chosen]!,
      paymentRef: shamCash ? reference.text.trim() : '',
      location: location,
    );
    setState(() {
      sending = true;
      error = null;
    });
    final failure = await widget.repo.add(order);
    if (failure == null) widget.onSent();
    if (!mounted) return;
    setState(() {
      sending = false;
      error = failure;
      if (failure == null) done = order;
    });
  }

  Widget form() {
    final subtotal = widget.lines.fold<int>(0, (sum, l) => sum + l.total);
    final fee = widget.venue.deliveryFees[area] ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('طلب توصيل من ${widget.venue.name}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        field(name, 'الاسم'),
        field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
        const Text('منطقة التوصيل'),
        Wrap(
          spacing: 8,
          children: [
            for (final e in widget.venue.deliveryFees.entries)
              ChoiceChip(
                label: Text('${e.key} (${money(e.value)})'),
                selected: area == e.key,
                selectedColor: brand,
                onSelected: (_) => setState(() => area = e.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        field(address, 'العنوان بالتفصيل'),
        OutlinedButton.icon(
          onPressed: locating ? null : locate,
          icon: Icon(location.isEmpty ? Icons.my_location : Icons.check_circle,
              color: gold),
          label: Text(locating
              ? 'عم نحدد موقعك...'
              : location.isEmpty
                  ? 'أضف موقعي عالخريطة (اختياري)'
                  : 'انضاف موقعك'),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < widget.lines.length; i++)
          field(notes[i], 'ملاحظة على ${widget.lines[i].name} (اختياري)'),
        field(note, 'ملاحظة (اختياري)'),
        DetailRows([
          for (final l in widget.lines)
            ['${l.quantity} × ${l.name}', money(l.total)],
          ['المجموع', money(subtotal)],
          ['التوصيل', area == null ? 'اختر المنطقة' : money(fee)],
          ['الإجمالي', money(subtotal + fee)],
        ]),
        const SizedBox(height: 8),
        const Text('طريقة الدفع'),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('نقداً عند الاستلام'),
              selected: !shamCash,
              selectedColor: brand,
              onSelected: (_) => setState(() => shamCash = false),
            ),
            if (widget.venue.shamCash.isNotEmpty)
              ChoiceChip(
                label: const Text('شام كاش'),
                selected: shamCash,
                selectedColor: brand,
                onSelected: (_) => setState(() => shamCash = true),
              ),
          ],
        ),
        if (shamCash) ...[
          if (widget.venue.shamCash == Repository.testShamCash)
            const Text('حساب تجريبي، لا تحوّل أي مبلغ', style: _errorStyle),
          Text('حوّل ${money(subtotal + fee)} إلى حساب:'),
          SelectableText(widget.venue.shamCash,
              style: const TextStyle(color: gold, fontSize: 16)),
          const SizedBox(height: 8),
          field(reference, 'رقم عملية التحويل'),
        ],
        if (error != null) Text(error!, style: _errorStyle),
        const SizedBox(height: 8),
        Shake(
          trigger: attempts,
          child: FilledButton.icon(
              onPressed: sending ? null : submit,
              icon: const Icon(Icons.send),
              label: Text(sending ? 'عم نرسل...' : 'أرسل الطلب')),
        ),
        if (sending) const CoffeeLoader(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = done;
    return sheetBody(context, order == null ? form() : Receipt(order));
  }
}
