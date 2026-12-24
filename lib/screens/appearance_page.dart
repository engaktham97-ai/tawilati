import 'package:flutter/material.dart';

import '../appearance.dart';
import '../theme.dart';

/// اللغة والمظهر والخلفيات ومؤثرات اللمس.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  Widget section(String title, Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: cardBox(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );

  Widget tile(
          {required bool on,
          required String label,
          required VoidCallback onTap,
          IconData? icon,
          List<Color>? colors,
          double height = 92}) =>
      GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: height,
          decoration: BoxDecoration(
            color: cardColor,
            gradient: colors == null
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: colors),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? gold : line, width: on ? 2 : 1),
            boxShadow: [
              if (on) BoxShadow(color: gold.withAlpha(70), blurRadius: 12),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) Icon(icon, color: gold, size: 28),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: on ? gold : fg)),
            ],
          ),
        ),
      );

  Widget toggle(String title, ValueNotifier<bool> value, String key) =>
      ValueListenableBuilder<bool>(
        valueListenable: value,
        builder: (_, on, __) => Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(title),
            value: on,
            onChanged: (v) => setSwitch(value, key, v),
          ),
        ),
      );

  static const backgrounds = [
    ('auto', 'تلقائي', Icons.auto_awesome, [Color(0xFF2A2F3D), Color(0xFF1B1F29)]),
    ('snow', 'ثلج', Icons.ac_unit, [Color(0xFF3D4A63), Color(0xFF232A3A)]),
    ('rain', 'مطر', Icons.water_drop, [Color(0xFF233A4A), Color(0xFF141F2A)]),
    ('petals', 'ورد', Icons.local_florist, [Color(0xFF4A2F3C), Color(0xFF261B24)]),
    ('leaves', 'خريف', Icons.eco, [Color(0xFF52371A), Color(0xFF2A1D10)]),
    ('lanterns', 'فوانيس', Icons.lightbulb, [Color(0xFF3B2F55), Color(0xFF1D1830)]),
    ('steam', 'قهوة', Icons.local_cafe, [Color(0xFF45301F), Color(0xFF1F150E)]),
    ('none', 'إيقاف', Icons.block, [Color(0xFF262A34), Color(0xFF1B1F29)]),
  ];

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          section(
            'لغة التطبيق',
            Row(
              children: [
                Expanded(
                    child: tile(
                        on: true,
                        label: 'العربية (AR)',
                        onTap: () {},
                        height: 52)),
                const SizedBox(width: 8),
                Expanded(
                    child: tile(
                        on: false,
                        label: 'English (قريباً)',
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('الإنكليزية قريباً'))),
                        height: 52)),
              ],
            ),
          ),
          section(
            'مظهر التطبيق',
            ValueListenableBuilder<ThemeMode>(
              valueListenable: appearance,
              builder: (_, mode, __) => Row(
                children: [
                  for (final (value, label, icon) in const [
                    (ThemeMode.dark, 'ليلي ذهبي', Icons.dark_mode),
                    (ThemeMode.light, 'فاتح', Icons.light_mode),
                    (ThemeMode.system, 'حسب التلفون', Icons.phone_android),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: tile(
                            on: mode == value,
                            label: label,
                            icon: icon,
                            onTap: () => setAppearance(value)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          section(
            '✨ الخلفيات المتحركة والمؤثرات',
            ValueListenableBuilder<String>(
              valueListenable: backdrop,
              builder: (_, chosen, __) => LayoutBuilder(
                builder: (_, c) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (key, label, icon, colors) in backgrounds)
                      SizedBox(
                        width: (c.maxWidth - 24) / 4,
                        child: tile(
                            on: chosen == key,
                            label: label,
                            icon: icon,
                            colors: colors,
                            onTap: () => setBackdrop(key)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          section(
            'مؤثرات اللمس والصوت',
            Column(
              children: [
                toggle('الاهتزازات التفاعلية', haptics, 'haptics'),
                toggle('صوت التنبيه', sounds, 'sounds'),
              ],
            ),
          ),
        ],
      );
}
