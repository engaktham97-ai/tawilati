import 'package:flutter/material.dart';

const bg = Color(0xFF1D0906);
const bg2 = Color(0xFF2A1A14);
const cardColor = Color(0xFF332119);
const line = Color(0xFF55382A);
const fg = Color(0xFFF6ECE2);
const muted = Color(0xFFBDA493);
const brand = Color(0xFF8A3D0C);
const gold = Color(0xFFE0A030);

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
      primary: gold,
      surface: bg2,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: brand,
        foregroundColor: fg,
        shape: shape,
        minimumSize: const Size.fromHeight(46),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        side: const BorderSide(color: line),
        shape: shape,
        minimumSize: const Size.fromHeight(46),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

BoxDecoration cardBox() => BoxDecoration(
      color: cardColor,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(16),
    );

/// مكان الصورة إلى حين توفر صور المطاعم.
class Picture extends StatelessWidget {
  final String name;
  const Picture(this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(' ');
    var word = words.length > 1 ? words[1] : words[0];
    if (word.startsWith('ال') && word.length > 2) word = word.substring(2);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const RadialGradient(colors: [Color(0xFF6B3316), bg]),
      ),
      child: Text(
        word.substring(0, 1),
        style: const TextStyle(
            fontSize: 44, fontWeight: FontWeight.bold, color: gold),
      ),
    );
  }
}
