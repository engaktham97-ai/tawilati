import 'package:flutter/material.dart';

import '../anim.dart';
import '../models.dart';
import '../photos.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../winter.dart';
import '../widgets.dart';
import 'login_screen.dart';
import 'sheets.dart';

class VenueScreen extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  final int? initialHour;
  final List<OrderLine> initialCart;
  const VenueScreen(
      {super.key,
      required this.repo,
      required this.venue,
      this.initialHour,
      this.initialCart = const []});

  @override
  State<VenueScreen> createState() => _VenueScreenState();
}

class _VenueScreenState extends State<VenueScreen> {
  final Map<String, OrderLine> cart = {};
  String search = '';
  late int hour = widget.initialHour ?? widget.repo.hour;

  @override
  void initState() {
    super.initState();
    for (final l in widget.initialCart) {
      cart[l.name] = l;
    }
    if (widget.initialHour != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => book());
    }
  }

  Future<void> book() => open(BookingSheet(
      repo: widget.repo,
      venue: widget.venue,
      initialHour: hour,
      lines: cart.values.toList(),
      onSent: () => setState(cart.clear)));

  /// شي مو موجود بالمينيو: الزبون بيكتبه والمحل بيحدد سعره.
  Future<void> addCustom() async {
    var text = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('شو بدك تضيف؟'),
        content: TextField(autofocus: true, onChanged: (v) => text = v),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('ضيف')),
        ],
      ),
    );
    final name = text.trim();
    if (ok == true && name.isNotEmpty && mounted) change(name, 0, 1);
  }

  Widget overviewTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.venue.phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => callPhone(context, widget.venue.phone),
                    icon: const Icon(Icons.call, color: gold),
                    label: const Text('اتصال'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openWhatsApp(
                        context, 'مرحبا، عندي استفسار', widget.venue.phone),
                    icon: const Icon(Icons.chat, color: gold),
                    label: const Text('واتساب'),
                  ),
                ),
              ],
            ),
          ],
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
            if (widget.repo.workingHours(widget.venue) case final w?) ...[
              ['الدوام', 'من ${w[0]}:00 إلى ${w[1]}:00'],
              [
                'هلق',
                widget.repo.isOpenAt(widget.venue, DateTime.now().hour)
                    ? 'فاتح'
                    : 'مسكّر'
              ],
            ],
            ['النوع', widget.venue.type],
            ['المنطقة', widget.venue.area],
            [
              'الدفع',
              widget.venue.shamCash.isEmpty ? 'نقداً' : 'نقداً أو شام كاش'
            ],
            if (widget.venue.phone.isNotEmpty) ['الهاتف', widget.venue.phone],
            if (!delivers) ['التوصيل', 'لا يوجد'],
            if (delivers) ['التوصيل', 'متوفر'],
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
          Builder(
            builder: (button) => IconButton(
              onPressed: () {
                flyToCart(button);
                change(name, price, 1);
              },
              icon: const Icon(Icons.add_circle, color: gold),
            ),
          ),
        ],
      );

  Widget card(String title, String subtitle, Widget? action) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: cardBox(),
        child: Row(
          children: [
            ItemPicture(
                widget.venue.type, photoId(widget.venue.name, title)),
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

  void surprise() {
    final items = widget.repo
        .menuOf(widget.venue)
        .where((i) => i.available && i.category != 'أراكيل')
        .toList();
    if (items.isEmpty) return;
    showDialog<void>(context: context, builder: (_) => SurpriseDialog(items));
  }

  Widget menuTab() {
    final items = widget.repo
        .menuOf(widget.venue)
        .where((i) => i.name.contains(search.trim()))
        .toList();
    final categories = items.map((i) => i.category).toSet();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          onPressed: surprise,
          icon: const Icon(Icons.casino, color: gold),
          label: const Text('ما بتعرف شو تطلب؟'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: addCustom,
          icon: const Icon(Icons.add, color: gold),
          label: const Text('ضيف شي مو موجود بالمينيو'),
        ),
        for (final l in cart.values.where((l) =>
            l.price == 0 &&
            !widget.repo.menuOf(widget.venue).any((i) => i.name == l.name)))
          card(l.name, 'إضافة منك · السعر حسب المحل', counter(l.name, 0)),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: search,
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search), hintText: 'دوّر بالمينيو'),
          onChanged: (value) => setState(() => search = value),
        ),
        const SizedBox(height: 12),
        for (final c in categories) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(c, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final (n, i) in items.where((i) => i.category == c).indexed)
            FadeSlideIn(
              index: n,
              child: card(
              i.name,
              '${i.price == 0 ? 'السعر حسب المحل' : money(i.price)} · ${i.available ? 'متوفر' : 'خلص'}',
              i.available ? counter(i.name, i.price) : null,
            )),
        ],
      ],
    );
  }

  Widget offersTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.repo.offersOf(widget.venue).isEmpty)
            const Center(child: Text('لا توجد عروض حالياً')),
          for (final o in widget.repo.offersOf(widget.venue))
            card(
              o.title,
              '${o.details}\n${money(o.price)} بدل ${money(o.oldPrice)}',
              counter(o.title, o.price),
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
            for (final h in const [13, 15, 19, 20, 21, 22]
                .where((h) => widget.repo.isOpenAt(widget.venue, h)))
              ChoiceChip(
                label: Text('$h:00'),
                selected: hour == h,
                selectedColor: brand,
                onSelected: (_) => setState(() => hour = h),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TableNumbers(
          tables: widget.venue.tables,
          free: widget.venue.tables
              .where((t) => !widget.repo.isTaken(widget.venue, t, time))
              .toList(),
        ),
        const SizedBox(height: 8),
        const Text('الأرقام الباهتة محجوزة',
            textAlign: TextAlign.center, style: TextStyle(color: muted)),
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
        body: WinterScene(
          force: widget.venue.type == 'كافيه' ? 'steam' : null,
          child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              expandedHeight: 230,
              backgroundColor: bg,
              actions: [
                ListenableBuilder(
                  listenable: widget.repo,
                  builder: (_, __) => HeartButton(
                    on: widget.repo.favorites.contains(venue),
                    onPressed: () => widget.repo.toggleFavorite(venue),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                title: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                      color: bg.withAlpha(220),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(venue.name,
                      style: const TextStyle(color: fg, fontSize: 16)),
                ),
                titlePadding: const EdgeInsetsDirectional.only(
                    start: 48, bottom: 60),
                background: heroPicture(venue.name),
              ),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(48),
                child: ColoredBox(
                  color: bg,
                  child: TabBar(
                    tabs: [
                      Tab(text: 'نظرة عامة'),
                      Tab(text: 'المينيو'),
                      Tab(text: 'العروض'),
                      Tab(text: 'الطاولات'),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              overviewTab(),
              ListenableBuilder(
                listenable: widget.repo,
                builder: (_, __) => menuTab(),
              ),
              offersTab(),
              tablesTab(),
            ],
          ),
        ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FirstHint(
                    id: 'hint-venue',
                    text:
                        'اكبس + جنب يلي بدك ياه، وبعدين اطلب توصيل أو احجز طاولة'),
                if (cart.isNotEmpty && delivers) ...[
                  FilledButton.icon(
                    icon: const Icon(Icons.delivery_dining),
                    onPressed: () => open(OrderSheet(
                      repo: widget.repo,
                      venue: venue,
                      lines: cart.values.toList(),
                      onSent: () => setState(cart.clear),
                    )),
                    label: total == 0
                        ? const Text('اطلب توصيل')
                        : AnimatedMoney('اطلب توصيل · ', total),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: book,
                  icon: const Icon(Icons.table_restaurant, color: gold),
                  label: Text(cart.isEmpty
                      ? 'احجز طاولة'
                      : 'احجز طاولة مع الطلب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
