import 'package:flutter/material.dart';

import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';

class WelcomeScreen extends StatelessWidget {
  final VoidCallback onStart;
  const WelcomeScreen({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            gradient: RadialGradient(
                radius: 1.1, colors: [Color(0xFF1565A8), bg]),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(),
                const Icon(Icons.restaurant_menu, size: 72, color: gold),
                const SizedBox(height: 16),
                Text('Booking Advisor',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('احجز طاولتك واطلب أكلك من أفضل الأماكن',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20)),
                const Spacer(),
                FilledButton(onPressed: onStart, child: const Text('ابدأ')),
              ],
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
