import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// المظهر: الليل الذهبي هو الأصل، والفاتح بقلب الإضاءة.
final ValueNotifier<ThemeMode> appearance = ValueNotifier(ThemeMode.dark);

/// الخلفية المتحركة: auto, snow, rain, petals, leaves, lanterns, steam, none.
final ValueNotifier<String> backdrop = ValueNotifier('auto');

final ValueNotifier<bool> haptics = ValueNotifier(true);
final ValueNotifier<bool> sounds = ValueNotifier(true);
final ValueNotifier<bool> useLocation = ValueNotifier(true);

Future<void> setSwitch(ValueNotifier<bool> target, String key, bool value) async {
  target.value = value;
  try {
    final store = await SharedPreferences.getInstance();
    await store.setBool(key, value);
  } catch (_) {}
}

/// صورة الحساب (على هذا التلفون) ونصف قطر «قريب مني».
final ValueNotifier<String?> avatar = ValueNotifier(null);
final ValueNotifier<double> searchRadius = ValueNotifier(5);

Future<void> setAvatar(String data) async {
  avatar.value = data;
  try {
    final store = await SharedPreferences.getInstance();
    await store.setString('avatar', data);
  } catch (_) {}
}

void setRadius(double km) {
  searchRadius.value = km;
  SharedPreferences.getInstance()
      .then((s) => s.setDouble('radius', km))
      .ignore();
}

Future<void> loadAppearance() async {
  try {
    final store = await SharedPreferences.getInstance();
    final saved = store.getString('appearance2');
    appearance.value = ThemeMode.values
        .firstWhere((m) => m.name == saved, orElse: () => ThemeMode.dark);
    backdrop.value = store.getString('backdrop') ?? 'auto';
    haptics.value = store.getBool('haptics') ?? true;
    avatar.value = store.getString('avatar');
    searchRadius.value = store.getDouble('radius') ?? 5;
    sounds.value = store.getBool('sounds') ?? true;
    useLocation.value = store.getBool('useLocation') ?? true;
  } catch (_) {}
}

Future<void> setAppearance(ThemeMode mode) async {
  appearance.value = mode;
  try {
    final store = await SharedPreferences.getInstance();
    await store.setString('appearance2', mode.name);
  } catch (_) {}
}

Future<void> setBackdrop(String value) async {
  backdrop.value = value;
  try {
    final store = await SharedPreferences.getInstance();
    await store.setString('backdrop', value);
  } catch (_) {}
}

// يقلب الإضاءة ويُبقي درجة اللون. تطبيقه مرتين يعيد الأصل.
const _invert = ColorFilter.matrix(<double>[
  0.574, -1.430, -0.144, 0, 255, //
  -0.426, -0.430, -0.144, 0, 255, //
  -0.426, -1.430, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
]);

/// الوضع الفاتح للتطبيق كله.
class DarkFilter extends StatelessWidget {
  final Widget child;
  const DarkFilter({super.key, required this.child});

  static bool isLight(BuildContext context) =>
      appearance.value == ThemeMode.light ||
      (appearance.value == ThemeMode.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.light);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appearance,
        builder: (context, _, __) => isLight(context)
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
        builder: (context, _, __) => DarkFilter.isLight(context)
            ? ColorFiltered(colorFilter: _invert, child: child)
            : child,
      );
}
