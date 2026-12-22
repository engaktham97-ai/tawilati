import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'sheets.dart';

class VenueScreen extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  final int? initialHour;
  const VenueScreen(
      {super.key, required this.repo, required this.venue, this.initialHour});

  @override
  State<VenueScreen> createState() => _VenueScreenState();
}

class _VenueScreenState extends State<VenueScreen> {
  final Map<String, OrderLine> cart = {};
  late int hour = widget.initialHour ?? widget.repo.hour;

  @override
  void initState() {
    super.initState();
    if (widget.initialHour != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => book());
    }
  }

  Future<void> book() => open(BookingSheet(
      repo: widget.repo, venue: widget.venue, initialHour: hour));

  Widget overviewTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(height: 200, child: Picture(widget.venue.name)),
          const SizedBox(height: 12),
          Text(widget.repo.rating(widget.venue),
              style: const TextStyle(color: gold)),
          const SizedBox(height: 8),
          Text('أوقات متاحة لـ ${widget.repo.guests} أشخاص يوم ${formatDate(widget.repo.date)}'),
          Wrap(
            spacing: 8,
            children: [
              for (final h in widget.repo.freeHours(widget.venue))
                ActionChip(
                  label: Text('$h:00'),
                  backgroundColor: brand,
                  onPressed: () {
                    hour = h;
                    book();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          DetailRows([
            ['النوع', widget.venue.type],
            ['المنطقة', widget.venue.area],
            [
              'الدفع',
              widget.venue.shamCash.isEmpty ? 'نقداً' : 'نقداً أو شام كاش'
            ],
            if (widget.venue.phone.isNotEmpty) ['الهاتف', widget.venue.phone],
            if (!delivers) ['التوصيل', 'لا يوجد'],
            for (final e in widget.venue.deliveryFees.entries)
              ['التوصيل إلى ${e.key}', money(e.value)],
          ]),
        ],
      );

  bool get delivers => widget.venue.deliveryFees.isNotEmpty;

  void change(String name, int price, int step) {
    setState(() {
      final quantity = (cart[name]?.quantity ?? 0) + step;
      if (quantity <= 0) {
        cart.remove(name);
      } else {
        cart[name] = OrderLine(name, price, quantity);
      }
    });
  }

  Future<void> open(Widget sheet) async {
    if (widget.repo.user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(repo: widget.repo)),
      );
    }
    if (!mounted || widget.repo.user == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bg2,
      builder: (_) => sheet,
    );
    if (mounted) setState(() {});
  }

  Widget counter(String name, int price) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed:
                cart.containsKey(name) ? () => change(name, price, -1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${cart[name]?.quantity ?? 0}'),
          IconButton(
            onPressed: () => change(name, price, 1),
            icon: const Icon(Icons.add_circle, color: gold),
          ),
        ],
      );

  Widget card(String title, String subtitle, Widget? action) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: cardBox(),
        child: Row(
          children: [
            ItemPicture(widget.venue.type),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      style: const TextStyle(color: muted, fontSize: 12)),
                ],
              ),
            ),
            if (action != null) action,
          ],
        ),
      );

  Widget menuTab() {
    final categories = widget.venue.menu.map((i) => i.category).toSet();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final c in categories) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(c, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final i in widget.venue.menu.where((i) => i.category == c))
            card(
              i.name,
              i.price == 0
                  ? 'السعر قريباً'
                  : '${money(i.price)} · ${i.available ? 'متوفر' : 'غير متوفر'}',
              delivers && i.available && i.price > 0
                  ? counter(i.name, i.price)
                  : null,
            ),
        ],
      ],
    );
  }

  Widget offersTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.venue.offers.isEmpty)
            const Center(child: Text('لا توجد عروض حالياً')),
          for (final o in widget.venue.offers)
            card(
              o.title,
              '${o.details}\n${money(o.price)} بدل ${money(o.oldPrice)}',
              delivers ? counter(o.title, o.price) : null,
            ),
        ],
      );

  Widget tablesTab() {
    final now = DateTime.now();
    final time = DateTime(now.year, now.month, now.day + 1, hour);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('الطاولات يوم ${formatDate(time)}'),
        Wrap(
          spacing: 8,
          children: [
            for (final h in const [13, 15, 19, 20, 21, 22])
              ChoiceChip(
                label: Text('$h:00'),
                selected: hour == h,
                selectedColor: brand,
                onSelected: (_) => setState(() => hour = h),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final t in widget.venue.tables)
          ListTile(
            leading: const Icon(Icons.table_restaurant),
            title: Text('طاولة ${t.number} - ${t.place}'),
            subtitle: Text('${t.seats} أشخاص'),
            trailing: Text(
              widget.repo.isTaken(widget.venue, t, time) ? 'محجوزة' : 'متاحة',
              style: const TextStyle(color: gold),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.venue;
    final total = cart.values.fold<int>(0, (sum, l) => sum + l.total);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(venue.name),
          actions: [
            ListenableBuilder(
              listenable: widget.repo,
              builder: (_, __) => IconButton(
                onPressed: () => widget.repo.toggleFavorite(venue),
                icon: Icon(
                    widget.repo.favorites.contains(venue)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: gold),
              ),
            ),
          ],
          backgroundColor: bg,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'نظرة عامة'),
              Tab(text: 'المينيو'),
              Tab(text: 'العروض'),
              Tab(text: 'الطاولات'),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                children: [overviewTab(), menuTab(), offersTab(), tablesTab()],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cart.isNotEmpty) ...[
                  FilledButton(
                    onPressed: () => open(OrderSheet(
                      repo: widget.repo,
                      venue: venue,
                      lines: cart.values.toList(),
                      onSent: () => setState(cart.clear),
                    )),
                    child: Text('اطلب توصيل · ${money(total)}'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(
                  onPressed: book,
                  child: const Text('احجز طاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
