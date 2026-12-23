import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// المظهر: حسب النظام أو فاتح أو داكن.
final ValueNotifier<ThemeMode> appearance = ValueNotifier(ThemeMode.light);

Future<void> loadAppearance() async {
  try {
    final store = await SharedPreferences.getInstance();
    final saved = store.getString('appearance');
    appearance.value = ThemeMode.values
        .firstWhere((m) => m.name == saved, orElse: () => ThemeMode.light);
  } catch (_) {}
}

Future<void> setAppearance(ThemeMode mode) async {
  appearance.value = mode;
  try {
    final store = await SharedPreferences.getInstance();
    await store.setString('appearance', mode.name);
  } catch (_) {}
}

// يقلب الإضاءة ويُبقي درجة اللون. تطبيقه مرتين يعيد الأصل.
const _invert = ColorFilter.matrix(<double>[
  0.574, -1.430, -0.144, 0, 255, //
  -0.426, -0.430, -0.144, 0, 255, //
  -0.426, -1.430, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
]);

/// الوضع الداكن للتطبيق كله.
class DarkFilter extends StatelessWidget {
  final Widget child;
  const DarkFilter({super.key, required this.child});

  static bool isDark(BuildContext context) =>
      appearance.value == ThemeMode.dark ||
      (appearance.value == ThemeMode.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.dark);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appearance,
        builder: (context, _, __) => isDark(context)
            ? ColorFiltered(colorFilter: _invert, child: child)
            : child,
      );
}

/// للصور الحقيقية: تُقلب مرة ثانية فتبقى بألوانها.
class KeepColors extends StatelessWidget {
  final Widget child;
  const KeepColors({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appearance,
        builder: (context, _, __) => DarkFilter.isDark(context)
            ? ColorFiltered(colorFilter: _invert, child: child)
            : child,
      );
}
