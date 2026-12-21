import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'login_screen.dart';

class VenueScreen extends StatelessWidget {
  final Repository repo;
  final Venue venue;
  const VenueScreen({super.key, required this.repo, required this.venue});

  Future<void> book(BuildContext context) async {
    if (repo.user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(repo: repo)),
      );
    }
    if (repo.user == null || !context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bg2,
      builder: (_) => BookingSheet(repo: repo, venue: venue),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(venue.name), backgroundColor: bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(height: 180, child: Picture(venue.name)),
          const SizedBox(height: 12),
          Text('${venue.type} - ${venue.area} · الدوام 12:00 - 23:00',
              style: const TextStyle(color: muted)),
          const SizedBox(height: 16),
          Text('القائمة', style: Theme.of(context).textTheme.titleLarge),
          for (final item in Repository.menus[venue.type] ?? const <String>[])
            ListTile(title: Text(item), dense: true),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => book(context),
            child: const Text('احجز طاولة'),
          ),
        ],
      ),
    );
  }
}

class BookingSheet extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  const BookingSheet({super.key, required this.repo, required this.venue});

  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  late final name = TextEditingController(text: widget.repo.user?.name);
  late final phone = TextEditingController(text: widget.repo.user?.phone);
  DateTime date = DateTime.now().add(const Duration(days: 1));
  int hour = 20;
  int guests = 2;
  String? error;
  Booking? done;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  void submit() {
    final time = DateTime(date.year, date.month, date.day, hour);
    if (name.text.trim().isEmpty || phone.text.trim().length < 9) {
      setState(() => error = 'اكتب الاسم ورقم هاتف صحيح');
      return;
    }
    if (!time.isAfter(DateTime.now())) {
      setState(() => error = 'اختر وقتاً قادماً');
      return;
    }
    setState(() {
      done = widget.repo.book(widget.venue, name.text.trim(),
          phone.text.trim(), time, guests);
    });
  }

  Widget row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: muted)),
            Text(value),
          ],
        ),
      );

  Widget receipt(Booking b) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('طاولتي', style: Theme.of(context).textTheme.headlineSmall),
          Text('حجز رقم ${b.number}', style: const TextStyle(color: muted)),
          const Divider(color: line),
          row('المكان', b.venue.name),
          row('الاسم', b.name),
          row('الهاتف', b.phone),
          row('التاريخ', formatDate(b.time)),
          row('الساعة', '${b.time.hour}:00'),
          row('الأشخاص', '${b.guests}'),
          const Divider(color: line),
          Text(b.status.label, style: const TextStyle(color: gold)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('تمام'),
          ),
        ],
      );

  Widget form() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('حجز في ${widget.venue.name}',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 12),
          TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'رقم الهاتف')),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: pickDate, child: Text('التاريخ: ${formatDate(date)}')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final h in const [13, 14, 15, 18, 19, 20, 21, 22])
                ChoiceChip(
                  label: Text('$h:00'),
                  selected: hour == h,
                  selectedColor: brand,
                  onSelected: (_) => setState(() => hour = h),
                ),
            ],
          ),
          Row(
            children: [
              const Text('عدد الأشخاص'),
              IconButton(
                onPressed: guests > 1 ? () => setState(() => guests--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$guests'),
              IconButton(
                onPressed: guests < 20 ? () => setState(() => guests++) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Color(0xFFFF9D80))),
          FilledButton(onPressed: submit, child: const Text('أرسل طلب الحجز')),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final booking = done;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: booking == null ? form() : receipt(booking),
      ),
    );
  }
}
