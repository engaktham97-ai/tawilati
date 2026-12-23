import 'package:flutter/material.dart';

import 'anim.dart';

const bg = Color(0xFFFAF6F0);
const bg2 = Color(0xFFF4EDE3);
const cardColor = Color(0xFFFFFDF9);
const line = Color(0xFFE6DACB);
const fg = Color(0xFF3E342F);
const muted = Color(0xFF766A61);
const brand = Color(0xFFE9C6A6);
const gold = Color(0xFF8A5638);

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: bg,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: SoftTransition()},
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.light,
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
        gradient: const RadialGradient(colors: [Color(0xFFFBE3D0), Color(0xFFF1CDB0)]),
      ),
      child: Text(
        word.substring(0, 1),
        style: const TextStyle(
            fontSize: 44, fontWeight: FontWeight.bold, color: gold),
      ),
    );
  }
}

/// صورة مؤقتة للصنف أو العرض.
class ItemPicture extends StatelessWidget {
  final String type;
  const ItemPicture(this.type, {super.key});

  @override
  Widget build(BuildContext context) {
    final icon = type == 'كافيه'
        ? Icons.local_cafe
        : type == 'فندق'
            ? Icons.hotel
            : type == 'ملاهي'
            ? Icons.nightlife
            : Icons.restaurant;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const RadialGradient(colors: [Color(0xFFFBE3D0), Color(0xFFF1CDB0)]),
      ),
      child: Icon(icon, color: gold),
    );
  }
}

class DetailRows extends StatelessWidget {
  final List<List<String>> rows;
  const DetailRows(this.rows, {super.key});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r[0], style: const TextStyle(color: muted)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(r[1], textAlign: TextAlign.end)),
                ],
              ),
            ),
        ],
      );
}
