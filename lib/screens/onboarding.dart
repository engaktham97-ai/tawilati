import 'package:flutter/material.dart';

import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';

/// ثلاث شرائح تشرح طريقة الاستعمال.
class WelcomeScreen extends StatefulWidget {
  final VoidCallback onStart;
  const WelcomeScreen({super.key, required this.onStart});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const slides = [
    ['Booking Advisor', 'أحلى المقاهي والمطاعم بين إيديك'],
    ['احجز طاولتك', 'اختار المكان والوقت والطاولة من رسمة الصالة'],
    ['اطلب لعندك', 'ضيف من المينيو، وتابع طلبك لحد ما يوصل'],
  ];
  final pages = PageController();
  int page = 0;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void next() {
    if (page == slides.length - 1) return widget.onStart();
    pages.nextPage(
        duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: FloatingBackground(
          colors: const [Color(0xFFF1F7FD), Color(0xFFC9DEF1)],
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                        onPressed: widget.onStart, child: const Text('تخطي')),
                  ),
                  Expanded(
                    child: PageView(
                      controller: pages,
                      onPageChanged: (i) => setState(() => page = i),
                      children: [
                        for (var i = 0; i < slides.length; i++)
                          Center(
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  FadeSlideIn(
                                    index: 0,
                                    child: i == 0
                                        ? const CafeHero()
                                        : Icon(
                                            i == 1
                                                ? Icons.table_restaurant
                                                : Icons.delivery_dining,
                                            size: 150,
                                            color: gold),
                                  ),
                                  const SizedBox(height: 24),
                                  FadeSlideIn(
                                    index: 2,
                                    child: Text(slides[i][0],
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium),
                                  ),
                                  const SizedBox(height: 8),
                                  FadeSlideIn(
                                    index: 4,
                                    child: Text(slides[i][1],
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 18)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < slides.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.all(4),
                          width: i == page ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == page ? gold : line,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: next,
                    icon: Icon(page == slides.length - 1
                        ? Icons.local_cafe
                        : Icons.arrow_forward),
                    label: Text(
                        page == slides.length - 1 ? 'ابدأ' : 'التالي'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class AreaScreen extends StatefulWidget {
  final Repository repo;
  final VoidCallback onDone;
  const AreaScreen({super.key, required this.repo, required this.onDone});

  @override
  State<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends State<AreaScreen> {
  bool loading = false;

  Future<void> choose(String area) async {
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    widget.repo.chooseArea(area);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CoffeeLoader(size: 130),
                        SizedBox(height: 16),
                        Text('عم نجهّز أماكنك...'),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () {
                            widget.repo.chooseArea(null);
                            widget.onDone();
                          },
                          child: const Text('تخطي'),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text('وين منوصّلك؟',
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      const Text('الحراك - درعا · اختر منطقتك لنحسب التوصيل',
                          style: TextStyle(color: muted)),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final a in Repository.areas)
                            ActionChip(
                              avatar: const Icon(Icons.place, color: gold),
                              label: Text(a),
                              backgroundColor: brand,
                              onPressed: () => choose(a),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      );
}
