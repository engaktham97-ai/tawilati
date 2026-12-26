import 'package:flutter/material.dart';

import '../anim.dart';
import '../models.dart';
import '../photos.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';

/// المينيو والعروض. السلة مشتركة مع الصفحة اللي فتحتها.
/// لما [picking] صحيح يكون الاختيار وجبة مع الحجز، وإلا أوردر توصيل.
class MenuPage extends StatefulWidget {
  final Repository repo;
  final Venue venue;
  final Map<String, OrderLine> cart;
  final bool picking;
  final Future<void> Function(BuildContext context)? onOrder;
  const MenuPage(
      {super.key,
      required this.repo,
      required this.venue,
      required this.cart,
      this.picking = false,
      this.onOrder});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  String search = '';
  String? section; // القسم المختار، أو الكل
  Map<String, OrderLine> get cart => widget.cart;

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

  void surprise() {
    final items = widget.repo
        .menuOf(widget.venue)
        .where((i) => i.available && i.category != 'أراكيل')
        .toList();
    if (items.isEmpty) return;
    showDialog<void>(context: context, builder: (_) => SurpriseDialog(items));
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

  Widget list() {
    final menu = widget.repo.menuOf(widget.venue);
    final offers = widget.repo.offersOf(widget.venue);
    // يلي خلص ما بيبين للزبون ولا بيضل بسلته
    final gone = {for (final i in menu) if (!i.available) i.name};
    cart.removeWhere((name, _) => gone.contains(name));
    final items = menu
        .where((i) => i.available && i.name.contains(search.trim()))
        .toList();
    final used = items.map((i) => i.category).toSet();
    final sections =
        widget.repo.sectionsOf(widget.venue).where(used.contains).toList();
    final categories = sections.contains(section) ? [section!] : sections;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextFormField(
          initialValue: search,
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search), hintText: 'دوّر بالمينيو'),
          onChanged: (value) => setState(() => search = value),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: addCustom,
          icon: const Icon(Icons.add, color: gold),
          label: const Text('ضيف شي مو موجود بالمينيو'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: surprise,
          icon: const Icon(Icons.casino, color: gold),
          label: const Text('ما بتعرف شو تطلب؟'),
        ),
        if (sections.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in <String?>[null, ...sections])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s ?? 'الكل'),
                      selected: section == s,
                      selectedColor: brand,
                      onSelected: (_) => setState(() => section = s),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        for (final l in cart.values.where((l) =>
            l.price == 0 && !menu.any((i) => i.name == l.name)))
          card(l.name, 'إضافة منك · السعر حسب المحل', counter(l.name, 0)),
        if (offers.isNotEmpty) ...[
          Text('العروض', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final o in offers)
            card(
              o.title,
              '${o.details}\n${money(o.price)} بدل ${money(o.oldPrice)}',
              counter(o.title, o.price),
            ),
        ],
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
                  i.price == 0 ? 'السعر حسب المحل' : money(i.price),
                  counter(i.name, i.price),
                )),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) => page(context),
      );

  Widget page(BuildContext context) {
    for (final i in widget.repo.menuOf(widget.venue)) {
      if (!i.available) cart.remove(i.name);
    }
    final total = cart.values.fold<int>(0, (sum, l) => sum + l.total);
    final delivers = widget.venue.deliveryFees.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text('منيو ${widget.venue.name}')),
      body: list(),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: widget.picking
              ? FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('تم الاختيار'))
              : widget.onOrder == null || !delivers
                  ? const SizedBox()
                  : FilledButton.icon(
                      icon: const Icon(Icons.delivery_dining),
                      onPressed: cart.isEmpty
                          ? null
                          : () async {
                              await widget.onOrder!(context);
                              if (mounted) setState(() {});
                            },
                      label: cart.isEmpty
                          ? const Text('اختار من المنيو')
                          : total == 0
                              ? const Text('اطلب توصيل')
                              : AnimatedMoney('اطلب توصيل · ', total),
                    ),
        ),
      ),
    );
  }
}
