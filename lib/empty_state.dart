import 'package:flutter/material.dart';

import 'theme.dart';

/// صفحة فارغة: أيقونة داخل دائرة تنبض، عنوان، شرح، وزر.
class EmptyState extends StatefulWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? button;
  final VoidCallback? onPressed;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.button,
    this.onPressed,
  });

  @override
  State<EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<EmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.04).animate(controller),
              child: CircleAvatar(
                radius: 56,
                backgroundColor: gold.withAlpha(30),
                child: Icon(widget.icon, size: 46, color: gold),
              ),
            ),
            const SizedBox(height: 26),
            Text(widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(widget.text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted)),
            if (widget.button != null && widget.onPressed != null) ...[
              const SizedBox(height: 30),
              SizedBox(
                width: 240,
                child: FilledButton(
                  onPressed: widget.onPressed,
                  style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52)),
                  child: Text(widget.button!,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      );
}
