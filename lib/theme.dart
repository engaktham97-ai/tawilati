import 'package:flutter/material.dart';

import 'anim.dart';
import 'photos.dart';

const bg = Color(0xFF0F121A);
const bg2 = Color(0xFF151923);
const cardColor = Color(0xFF1B1F29);
const line = Color(0xFF353A46);
const fg = Color(0xFFF4F1EA);
const muted = Color(0xFF9BA0AD);
const brand = Color(0xFF453A22);
const gold = Color(0xFFE3BC5E);

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: SoftTransition()},
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
      primary: gold,
      onPrimary: bg,
      surface: bg2,
      onSurface: fg,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: bg,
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
      gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF232835), Color(0xFF171B25)]),
      border: Border.all(color: gold.withAlpha(60)),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
            color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 6)),
      ],
    );

const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFF2D487), Color(0xFFC99A3C)]);

/// مكان الصورة إلى حين توفر صور المطاعم.
class Picture extends StatelessWidget {
  final String name;
  const Picture(this.name, {super.key});

  @override
  Widget build(BuildContext context) =>
      Photo(photoId(name), fallback: letter(context));

  Widget letter(BuildContext context) {
    final words = name.trim().split(' ');
    var word = words.length > 1 ? words[1] : words[0];
    if (word.startsWith('ال') && word.length > 2) word = word.substring(2);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const RadialGradient(colors: [Color(0xFF3A3426), Color(0xFF26231D)]),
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
  final String id;
  const ItemPicture(this.type, this.id, {super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: 64, height: 64, child: Photo(id, fallback: symbol(context)));

  Widget symbol(BuildContext context) {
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
        gradient: const RadialGradient(colors: [Color(0xFF3A3426), Color(0xFF26231D)]),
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
