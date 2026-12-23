import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'home_screen.dart';

/// بانر يقلّب عروض الأماكن، أو رسائل التطبيق إن لم توجد عروض.
class OffersBanner extends StatefulWidget {
  final Repository repo;
  const OffersBanner({super.key, required this.repo});

  @override
  State<OffersBanner> createState() => _OffersBannerState();
}

class _OffersBannerState extends State<OffersBanner> {
  final pages = PageController();
  late final Timer timer;
  int page = 0;
  int count = 1;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!pages.hasClients || count < 2) return;
      pages.animateToPage((page + 1) % count,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    pages.dispose();
    super.dispose();
  }

  Widget slide(IconData icon, String title, String text, Venue? venue) =>
      GestureDetector(
        onTap: venue == null
            ? null
            : () => openVenue(context, widget.repo, venue),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [brand, Color(0xFFE9F3FC)]),
          ),
          child: Row(
            children: [
              Icon(icon, size: 42, color: gold),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final slides = [
      for (final v in widget.repo.venues.where((v) => v.active))
        for (final o in widget.repo.offersOf(v))
          slide(Icons.local_offer, o.title,
              '${v.name} · ${money(o.price)} بدل ${money(o.oldPrice)}', v),
    ];
    if (slides.isEmpty) {
      slides.addAll([
        slide(Icons.event_seat, 'احجز طاولتك',
            'اختار الوقت والطاولة قبل ما تطلع', null),
        slide(Icons.delivery_dining, 'اطلب لعندك',
            'ضيف من المينيو وتابع طلبك', null),
        slide(Icons.casino, 'محتار؟', 'خلي دولاب الحظ يختارلك', null),
      ]);
    }
    count = slides.length;
    return SizedBox(
      height: 100,
      child: PageView(
        controller: pages,
        onPageChanged: (i) => page = i,
        children: slides,
      ),
    );
  }
}
