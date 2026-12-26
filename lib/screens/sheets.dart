import 'dart:async';

import 'package:geolocator/geolocator.dart';
import '../address_picker.dart';
import '../payment.dart';
import 'package:flutter/material.dart';

import '../anim.dart';
import '../delivery.dart';
import '../models.dart';
import 'map_pick.dart';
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
  final List<OrderLine> lines; // طلب مسبق من المينيو
  final VoidCallback? onSent;
  final Future<List<OrderLine>> Function(BuildContext context)? pickMeal;
  const BookingSheet(
      {super.key,
      required this.repo,
      required this.venue,
      this.initialHour,
      this.extra,
      this.lines = const [],
      this.onSent,
      this.pickMeal});

  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  late final name = TextEditingController(text: widget.repo.user?.name);
  late final phone = TextEditingController(text: widget.repo.user?.phone);
  final note = TextEditingController();
  late DateTime date = widget.repo.date;
  late int? hour = widget.initialHour;
  int minute = 0;
  late List<OrderLine> lines = widget.lines;
  late bool meal = widget.lines.isNotEmpty;
  late int guests = widget.repo.guests;
  String occasion = 'مع أصدقاء';
  bool kids = false;
  String governorate = 'درعا';
  String? area;
  String location = '';
  bool shamCash = false;
  final address = TextEditingController();
  final reference = TextEditingController();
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
    address.dispose();
    reference.dispose();
    super.dispose();
  }

  /// الملاحظة مع موقع الزبون وطريقة الدفع.
  String get fullNote {
    final where = [
      if (area != null) '$governorate - $area',
      if (address.text.trim().isNotEmpty) address.text.trim(),
      if (location.isNotEmpty) location,
    ].join('، ');
    return [
      note.text.trim(),
      if (meal && lines.isNotEmpty)
        'الطلب: ${lines.map((l) => '${l.quantity} × ${l.name}').join('، ')}',
      if (where.isNotEmpty) 'موقع الزبون: $where',
      shamCash
          ? 'الدفع: شام كاش، عملية ${reference.text.trim()}'
          : 'الدفع: كاش بالمحل',
    ].where((x) => x.isNotEmpty).join(' | ');
  }

  DateTime get time => DateTime(date.year, date.month, date.day, hour ?? 23,
      hour == null ? 59 : minute);

  /// ساعات الدوام بالترتيب من وقت الفتح.
  List<int> get openHours {
    final from = widget.repo.workingHours(widget.venue, date)?[0] ?? 9;
    return [
      for (var i = 0; i < 24; i++) (from + i) % 24
    ].where((h) {
      if (widget.repo.workingHours(widget.venue, date) == null) return h >= 9;
      return widget.repo.isOpenAt(widget.venue, h, date);
    }).toList();
  }

  String get hoursText {
    final w = widget.repo.workingHours(widget.venue, date);
    if (w == null) return 'المحل لسا ما حدد أوقات الدوام';
    return 'يوم ${const ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][date.weekday - 1]}: من ${clock(w[0])} إلى ${clock(w[1])}';
  }

  /// قائمة منسدلة من تحت، بترجع الخيار المكبوس.
  Future<int?> choose(String title, List<int> values, String Function(int) label) =>
      showModalBottomSheet<int>(
        context: context,
        backgroundColor: bg2,
        builder: (sheet) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final v in values)
                    ListTile(
                      title: Text(label(v), textAlign: TextAlign.center),
                      onTap: () => Navigator.of(sheet).pop(v),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  /// أول شي الساعة، وبعدها الدقيقة كل خمس دقائق.
  Future<void> pickTime() async {
    final now = DateTime.now();
    bool coming(int h, int m) =>
        DateTime(date.year, date.month, date.day, h, m).isAfter(now);
    final hours = openHours.where((h) => coming(h, 55)).toList();
    if (hours.isEmpty) {
      setState(() => error = 'خلصت ساعات هاليوم، اختار يوم تاني');
      return;
    }
    final h = await choose('اختار الساعة', hours, clock);
    if (h == null || !mounted) return;
    final m = await choose(
        'اختار الدقيقة',
        [for (var m = 0; m < 60; m += 5) if (coming(h, m)) m],
        (m) => clockOf(DateTime(date.year, date.month, date.day, h, m)));
    if (m == null || !mounted) return;
    setState(() {
      hour = h;
      minute = m;
      error = null;
      final chosen = table;
      if (chosen != null && widget.repo.isTaken(widget.venue, chosen, time)) {
        table = null;
      }
    });
  }

  Widget picker(IconData icon, String label, VoidCallback onTap) => Container(
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(label),
          trailing: const Icon(Icons.keyboard_arrow_down),
          onTap: onTap,
        ),
      );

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
        if (hour != null &&
            !widget.repo.isOpenAt(widget.venue, hour!, picked)) {
          hour = null;
        }
      });
    }
  }

  Future<void> submit() async {
    final chosen = table;
    String? problem;
    if (name.text.trim().isEmpty || phone.text.trim().length < 9) {
      problem = 'اكتب الاسم ورقم هاتف صحيح';
    } else if (hour == null) {
      problem = 'اختر الوقت';
    } else if (!time.isAfter(DateTime.now())) {
      problem = 'اختر وقتاً قادماً';
    } else if (!widget.repo.isOpenAt(widget.venue, hour!, date)) {
      problem = 'المكان مسكّر بهالساعة';
    } else if (!widget.repo.accepting(widget.venue)) {
      problem = 'المكان موقّف الحجوزات هلق';
    } else if (chosen == null) {
      problem = 'اختر طاولة';
    } else if (shamCash && reference.text.trim().isEmpty) {
      problem = 'اكتب رقم عملية التحويل';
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
      note: fullNote,
      time: time,
      guests: guests,
      table: chosen,
      occasion:
          [occasion, if (kids) 'في أطفال', ...extras].join(' + '),
    );
    setState(() {
      sending = true;
      error = null;
    });
    final failure = await widget.repo.add(booking);
    if (failure == null) widget.onSent?.call();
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
    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(text,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('حجز في ${widget.venue.name}',
            style: Theme.of(context).textTheme.titleLarge),
        title('الحجز لشو؟'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
            for (final (o, icon) in const [
              ('لحالي', Icons.person),
              ('مع أصدقاء', Icons.groups),
              ('عائلية', Icons.family_restroom),
              ('مناسبة شخصية', Icons.favorite),
              ('عيد ميلاد', Icons.cake),
              ('جلسة عمل', Icons.work),
            ])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                avatar: Icon(icon, size: 18, color: gold),
                showCheckmark: false,
                label: Text(o),
                selected: occasion == o,
                selectedColor: brand,
                onSelected: (_) => setState(() => occasion = o),
              )),
            ],
          ),
        ),
        title('في أطفال؟'),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, value) in const [('لا', false), ('نعم', true)])
              ChoiceChip(
                label: Text(label),
                selected: kids == value,
                selectedColor: brand,
                onSelected: (_) => setState(() => kids = value),
              ),
          ],
        ),
        title('اختر التاريخ'),
        picker(Icons.calendar_today, formatDate(date), pickDate),
        title('التوقيت'),
        Row(children: [
          Icon(Icons.circle,
              size: 12,
              color: widget.repo.workingHours(widget.venue) != null &&
                      widget.repo
                          .isOpenAt(widget.venue, DateTime.now().hour)
                  ? const Color(0xFF178A4A)
                  : muted),
          const SizedBox(width: 8),
          Expanded(child: Text(hoursText)),
        ]),
        const SizedBox(height: 8),
        picker(Icons.schedule, hour == null ? 'اختر الوقت' : clockOf(time),
            pickTime),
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
        title('رقم الطاولة'),
        if (free.isEmpty) const Text('لا توجد طاولة متاحة بهذا الوقت'),
        const SizedBox(height: 8),
        TableNumbers(
          tables: widget.venue.tables,
          free: free,
          selected: table,
          onPick: (t) => setState(() => table = t),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          secondary: const Icon(Icons.restaurant, color: gold),
          title: const Text('مع وجبة'),
          subtitle: const Text('اختار من المنيو ليتجهز طلبك'),
          value: meal,
          onChanged: (on) => setState(() => meal = on),
        ),
        if (meal) ...[
          if (lines.isNotEmpty)
            DetailRows([
              for (final l in lines)
                ['${l.quantity} × ${l.name}', priceText(l.total)],
            ]),
          OutlinedButton.icon(
            onPressed: widget.pickMeal == null
                ? null
                : () async {
                    final picked = await widget.pickMeal!(context);
                    if (mounted) setState(() => lines = picked);
                  },
            icon: const Icon(Icons.restaurant_menu, color: gold),
            label: const Text('افتح المنيو'),
          ),
        ],
        title('معلوماتك'),
        field(name, 'الاسم'),
        field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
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
        AddressField(
          governorate: governorate,
          area: area,
          detail: address,
          link: location,
          onPlace: (g, a) => setState(() {
            governorate = g;
            area = a;
          }),
          onLink: (v) => setState(() => location = v),
        ),
        PaySection(
          venue: widget.venue.name,
          account: widget.repo.shamCashCode(widget.venue),
          shamCash: shamCash,
          cashLabel: 'كاش بالمحل',
          reference: reference,
          onChanged: (v) => setState(() => shamCash = v),
        ),
        field(note, 'ملاحظة (اختياري)'),
        if (error != null) Text(error!, style: _errorStyle),
        Shake(
          trigger: attempts,
          child: FilledButton.icon(
              onPressed: sending ? null : submit,
              icon: const Icon(Icons.event_available),
              label: Text(sending ? 'عم نرسل...' : 'تأكيد الحجز')),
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
  String governorate = 'درعا';
  String? area;
  String? error;
  int attempts = 0;
  bool sending = false;
  Order? done;

  @override
  void initState() {
    super.initState();
    address.addListener(addressChanged);
  }

  @override
  void dispose() {
    wait?.cancel();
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

  int get subtotal => widget.lines.fold<int>(0, (sum, l) => sum + l.total);

  String found = ''; // رابط الموقع المستنتج من العنوان المكتوب
  String foundFor = ''; // العنوان اللي انبحث عنه
  bool searching = false;
  Timer? wait;

  /// موقع GPS إذا الزبون شاركه، وإلا المستنتج من العنوان.
  String get link => location.isNotEmpty
      ? location
      : foundFor == addressKey
          ? found
          : '';

  String get addressKey =>
      area == null ? '' : '$governorate|$area|${address.text.trim()}';

  Quote? get quote => widget.repo.quote(widget.venue, link, subtotal);

  void addressChanged() {
    wait?.cancel();
    wait = Timer(const Duration(milliseconds: 1500), () => lookUp());
    if (mounted) setState(() {});
  }

  Future<void> lookUp() async {
    final key = addressKey;
    final town = area;
    if (key.isEmpty || key == foundFor || location.isNotEmpty || searching) {
      return;
    }
    final detail = address.text.trim();
    setState(() => searching = true);
    final center = await findPlace('$town، $governorate، سوريا');
    (double, double)? exact;
    if (center != null && detail.isNotEmpty) {
      await Future<void>.delayed(const Duration(seconds: 1));
      exact = await findPlace('$detail، $town، $governorate، سوريا');
      // نتيجة بعيدة عن البلدة معناها مكان تاني بنفس الاسم
      if (exact != null &&
          Geolocator.distanceBetween(
                  center.$1, center.$2, exact.$1, exact.$2) >
              10000) {
        exact = null;
      }
    }
    if (!mounted) return;
    final at = exact ?? center;
    setState(() {
      searching = false;
      foundFor = key;
      found = at == null
          ? ''
          : 'https://maps.google.com/?q=${at.$1},${at.$2}'
              '${exact == null ? '&approx=1' : ''}';
    });
    // إذا تغيّر العنوان أثناء البحث منعيد
    if (addressKey != key) addressChanged();
  }

  Widget deliveryInfo() {
    final q = quote;
    final text = widget.repo.point(widget.venue) == null
        ? 'المحل لسا ما حدد موقعه للتوصيل'
        : area == null
            ? 'أجرة التوصيل بتنحسب تلقائياً من عنوانك'
            : searching || (location.isEmpty && foundFor != addressKey)
                ? 'عم نحسب أجرة التوصيل...'
                : link.isEmpty
                    ? 'ما قدرنا نعرف العنوان. تأكد من اسم البلدة، أو اضغط زر الموقع بطرف العنوان'
                    : q == null
                        ? 'هالعنوان برّا نطاق التوصيل'
                        : 'المسافة حوالي ${q.km.toStringAsFixed(1)} كم · التوصيل ${q.fee == 0 ? 'مجاني' : money(q.fee)}';
    final min = widget.repo.delivery.minOrder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(text, style: const TextStyle(color: gold)),
        if (link.isNotEmpty) ...[
          Text(
              location.isNotEmpty
                  ? 'محسوبة من موقع هاتفك (GPS)'
                  : 'محسوبة من العنوان المكتوب (تقديرية)',
              style: const TextStyle(color: muted, fontSize: 12)),
          TextButton.icon(
            onPressed: () => openLink(context, link),
            icon: const Icon(Icons.map, color: gold),
            label: const Text('شوف المكان على خرائط جوجل'),
          ),
        ],
        if (location.isNotEmpty)
          TextButton(
            onPressed: () {
              setState(() => location = '');
              addressChanged();
            },
            child: const Text('ما بدي موقعي الحالي، احسب من العنوان المكتوب'),
          ),
        if (subtotal < min)
          Text('الحد الأدنى للطلب ${money(min)}',
              style: const TextStyle(color: danger)),
      ],
    );
  }

  Future<void> submit() async {
    final chosen = area;
    if (name.text.trim().isEmpty ||
        phone.text.trim().length < 9 ||
        address.text.trim().isEmpty ||
        chosen == null) {
      setState(() {
        error = 'عبّي الاسم والهاتف والمنطقة والعنوان التفصيلي';
        attempts++;
      });
      return;
    }
    if (shamCash && widget.lines.any((l) => l.price == 0)) {
      setState(() {
        error = 'في أصناف سعرها لسا ما تحدد، اختار الدفع كاش';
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
    if (link.isEmpty && foundFor != addressKey) {
      wait?.cancel();
      await lookUp();
      if (mounted) {
        setState(() => error = 'راجع أجرة التوصيل واضغط إرسال مرة تانية');
      }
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
      area: '$governorate - $chosen',
      address: address.text.trim(),
      fee: quote?.fee ?? 0,
      paymentRef: shamCash ? reference.text.trim() : '',
      location: link,
    );
    final q = quote;
    if (q != null) {
      order.priced = true;
      order.zone = q.zone;
      order.courierDue = q.courierDue;
      order.appFee = q.appFee;
      order.freeBy = q.freeBy;
    }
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
    final fee = quote?.fee;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('طلب توصيل من ${widget.venue.name}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        field(name, 'الاسم'),
        field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
        AddressField(
          governorate: governorate,
          area: area,
          detail: address,
          link: location,
          onPlace: (g, a) {
            governorate = g;
            area = a;
            location = '';
            addressChanged();
          },
          onLink: (v) => setState(() => location = v),
        ),
        deliveryInfo(),
        const SizedBox(height: 12),
        for (var i = 0; i < widget.lines.length; i++)
          field(notes[i], 'ملاحظة على ${widget.lines[i].name} (اختياري)'),
        field(note, 'ملاحظة (اختياري)'),
        DetailRows([
          for (final l in widget.lines)
            ['${l.quantity} × ${l.name}', priceText(l.total)],
          if (fee != null)
            ['أجرة التوصيل', fee == 0 ? 'مجاني' : money(fee)],
          [
            widget.lines.any((l) => l.price == 0)
                ? 'الإجمالي (بدون غير المسعّر)'
                : 'الإجمالي',
            money(subtotal + (fee ?? 0))
          ],
        ]),
        const SizedBox(height: 8),
        PaySection(
          venue: widget.venue.name,
          account: widget.repo.shamCashCode(widget.venue),
          shamCash: shamCash,
          cashLabel: 'كاش عند وصول الدليفري',
          amount: money(subtotal + (fee ?? 0)),
          reference: reference,
          onChanged: (v) => setState(() => shamCash = v),
        ),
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
