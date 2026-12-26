import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../share.dart';
import '../theme.dart';
import '../verification.dart';
import '../widgets.dart';
import 'login_screen.dart';
import 'menu_page.dart';
import 'sheets.dart';

const _days = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد'
];
const _green = Color(0xFF178A4A);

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
  Venue get venue => widget.venue;
  Repository get repo => widget.repo;

  @override
  void initState() {
    super.initState();
    for (final l in widget.initialCart) {
      cart[l.name] = l;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialHour != null) {
        bookTable(widget.initialHour);
      } else if (widget.initialCart.isNotEmpty) {
        openMenu();
      }
    });
  }

  Future<void> push(Widget page) async {
    if (repo.user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(repo: repo)),
      );
    }
    if (!mounted || repo.user == null) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() {});
  }

  Future<void> bookTable([int? hour]) => push(Scaffold(
        appBar: AppBar(title: const Text('حجز طاولة')),
        body: BookingSheet(
          repo: repo,
          venue: venue,
          initialHour: hour,
          lines: cart.values.toList(),
          onSent: cart.clear,
          pickMeal: (context) async {
            await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => MenuPage(
                    repo: repo, venue: venue, cart: cart, picking: true)));
            return cart.values.toList();
          },
        ),
      ));

  Future<void> openMenu() => push(MenuPage(
        repo: repo,
        venue: venue,
        cart: cart,
        onOrder: (context) => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: bg2,
          builder: (_) => OrderSheet(
            repo: repo,
            venue: venue,
            lines: cart.values.toList(),
            onSent: cart.clear,
          ),
        ),
      ));

  /// الصفحة الثانية: حجز طاولة ولا أوردر؟
  Future<void> request() => push(Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('اطلب حجز')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('شو بدك تحجز من ${venue.name}؟',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              tile(Icons.table_restaurant, 'حجز طاولة',
                  'اختار الطاولة واليوم والساعة', () => bookTable()),
              tile(
                  Icons.delivery_dining,
                  'أوردر',
                  venue.deliveryFees.isEmpty
                      ? 'التوصيل مو متوفر، فيك تتفرج على المنيو'
                      : 'اختار من المنيو ومنوصلك ياه',
                  openMenu),
              const SizedBox(height: 8),
              hoursCard(),
            ],
          ),
        ),
      ));

  Widget tile(
          IconData icon, String title, String? subtitle, VoidCallback onTap) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: cardBox(),
        child: ListTile(
          leading: Icon(icon, color: gold),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: subtitle == null
              ? null
              : Text(subtitle,
                  style: const TextStyle(color: muted, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );

  Widget section(String title, Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: cardBox(),
        child: ExpansionTile(
          initiallyExpanded: true,
          shape: const Border(),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child],
        ),
      );

  bool get openNow => repo.isOpenAt(venue, DateTime.now().hour);

  Widget hoursCard() {
    final w = repo.workingHours(venue);
    final today = DateTime.now().weekday - 1;
    return section(
      'أوقات الدوام',
      w == null
          ? const Text('لسا ما انضافت أوقات الدوام',
              style: TextStyle(color: muted))
          : Column(
              children: [
                Row(children: [
                  Icon(Icons.circle,
                      size: 12, color: openNow ? _green : Colors.red),
                  const SizedBox(width: 8),
                  Text(openNow
                      ? 'مفتوح الآن · يغلق ${clock(w[1])}'
                      : 'مسكّر الآن · يفتح ${clock(w[0])}'),
                ]),
                const SizedBox(height: 8),
                for (var d = 0; d < 7; d++)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 6),
                    color: d == today ? brand : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(d == today ? '${_days[d]} (اليوم)' : _days[d]),
                        Text(() {
                          final x = repo.workingHours(
                              venue, DateTime(2024, 1, 1 + d))!;
                          return '${clock(x[0])} – ${clock(x[1])}';
                        }()),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> reportProblem() async {
    var text = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('شو المشكلة؟'),
        content: TextField(
            autofocus: true, maxLines: 3, onChanged: (v) => text = v),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('ابعت')),
        ],
      ),
    );
    if (ok != true || text.trim().isEmpty) return;
    final error = await repo.sendMessage('مشكلة - ${venue.name}',
        repo.user?.name ?? '', repo.user?.phone ?? '', text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'وصلتنا، شكراً')));
  }

  List<Widget> details() {
    final map = repo.mapLink(venue);
    final categories =
        repo.menuOf(venue).map((i) => i.category).toSet().join('، ');
    final about = repo.aboutOf(venue);
    final services = repo.servicesOf(venue);
    return [
      Row(
        children: [
          Expanded(
              child: Row(children: [
            Flexible(
                child: Text(venue.name,
                    style: Theme.of(context).textTheme.headlineSmall)),
            VerifyBadge(repo.venueVerified(venue.name) ? 'merchant' : null),
          ])),
          if (repo.workingHours(venue) != null)
            Chip(
              avatar: Icon(Icons.circle,
                  size: 12, color: openNow ? _green : Colors.red),
              label: Text(openNow ? 'مفتوح الآن' : 'مسكّر'),
            ),
        ],
      ),
      Text(repo.rating(venue), style: const TextStyle(color: gold)),
      const SizedBox(height: 4),
      Row(children: [
        const Icon(Icons.location_on, size: 18, color: gold),
        const SizedBox(width: 4),
        Expanded(
            child: Text(venue.area, style: const TextStyle(color: muted))),
      ]),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: map == null
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('المحل لسا ما حدد موقعه')))
            : () => openLink(context, map),
        icon: const Icon(Icons.map, color: gold),
        label: const Text('فتح في الخريطة'),
      ),
      const SizedBox(height: 12),
      section(
          'وصف ${venue.type == 'كافيه' ? 'الكافيه' : 'المكان'}',
          Text(about.isNotEmpty
              ? about
              : '${venue.type} ${venue.name}، ${venue.area}.\nبيقدم: $categories.')),
      section(
        'الخدمات',
        services.isEmpty
            ? const Text('لسا ما انضافت الخدمات',
                style: TextStyle(color: muted))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in services)
                    Chip(
                      avatar: Icon(serviceIcons[s] ?? Icons.check_circle,
                          size: 18, color: gold),
                      label: Text(s),
                    ),
                ],
              ),
      ),
      tile(Icons.restaurant_menu, 'قائمة الأطباق والمشروبات', null, openMenu),
      tile(Icons.flag_outlined, 'الإبلاغ عن مشكلة', null, reportProblem),
      hoursCard(),
      if (venue.phone.isNotEmpty)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => callPhone(context, venue.phone),
                icon: const Icon(Icons.call, color: gold),
                label: const Text('اتصال'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => openWhatsApp(
                    context, 'مرحبا، عندي استفسار', venue.phone),
                icon: const Icon(Icons.chat, color: gold),
                label: const Text('واتساب'),
              ),
            ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 230,
              backgroundColor: bg,
              actions: [
                ListenableBuilder(
                  listenable: repo,
                  builder: (_, __) => HeartButton(
                    on: repo.favorites.contains(venue),
                    onPressed: () => repo.toggleFavorite(venue),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                  background: heroPicture(venue.name)),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: ListenableBuilder(
                  listenable: repo,
                  builder: (_, __) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: details(),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: request,
              child: const Text('اطلب حجز'),
            ),
          ),
        ),
      );
}
