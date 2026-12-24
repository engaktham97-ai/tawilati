import 'package:flutter/material.dart';

import 'anim.dart';
import 'appearance.dart';
import 'photos.dart';

const bg = Color(0xFFFFFFFF);
const bg2 = Color(0xFFFFFFFF);
const cardColor = Color(0xFFFFFFFF);
const line = Color(0xFFEAE6E3);
const fg = Color(0xFF241C1F);
const muted = Color(0xFF7A7275);
const success = Color(0xFF178A4A);
const warning = Color(0xFFC77700);
const danger = Color(0xFFD93025);
const brand = Color(0xFFFFEDE2);
const gold = Color(0xFFFF5A00);

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Plex',
    brightness: Brightness.light,
    scaffoldBackgroundColor: bg,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: SoftTransition()},
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: gold,
      brightness: Brightness.light,
      primary: gold,
      onPrimary: bg,
      surface: bg2,
      onSurface: fg,
    ),
    iconTheme: const IconThemeData(size: 21, shadows: neonIcon),
    chipTheme: const ChipThemeData(
      side: neonSide,
      elevation: 4,
      shadowColor: neonColor,
      selectedShadowColor: neonColor,
      surfaceTintColor: Colors.transparent,
      backgroundColor: cardColor,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: bg,
        elevation: 8,
        shadowColor: neonColor,
        side: neonSide,
        shape: shape,
        minimumSize: const Size.fromHeight(50),
        textStyle: const TextStyle(
            fontFamily: 'Plex', fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        side: neonSide,
        backgroundColor: cardColor,
        elevation: 5,
        shadowColor: neonColor,
        surfaceTintColor: Colors.transparent,
        shape: shape,
        minimumSize: const Size.fromHeight(46),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: gold,
        backgroundColor: cardColor,
        side: neonSide,
        elevation: 5,
        shadowColor: neonColor,
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: neonSide),
    ),
  );
}

/// ظلال خفيفة بدل النيون.
const neonShadow = [
  BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
];
const cardGlow = [
  BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 3)),
];
const neonColor = Color(0xFFE4DEDA);
const neonEdge = Color(0xFFEAE6E3); // حافة البطاقات
const neonSide = BorderSide(color: neonColor, width: 1);
const neonIcon = <Shadow>[];

/// بطاقة بيضاء بظل خفيف.
class FrostCard extends StatelessWidget {
  final Widget child;
  const FrostCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        decoration: cardBox(),
        child: Material(type: MaterialType.transparency, child: child),
      );
}

BoxDecoration cardBox() => BoxDecoration(
      // تعبئة زجاجية: أبيض بشفافية 0.05 فوق الخلفية
      gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [cardColor, cardColor]),
      border: Border.all(color: neonEdge),
      borderRadius: BorderRadius.circular(20),
      boxShadow: cardGlow,
    );

const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFF6A14), Color(0xFFFF5A00)]);

/// مكان الصورة إلى حين توفر صور المطاعم.
class Picture extends StatelessWidget {
  final String name;
  final bool big;
  const Picture(this.name, {super.key, this.big = false});

  @override
  Widget build(BuildContext context) =>
      Photo(photoId(name),
          fallback: letter(context));

  Widget letter(BuildContext context) {
    final words = name.trim().split(' ');
    var word = words.length > 1 ? words[1] : words[0];
    if (word.startsWith('ال') && word.length > 2) word = word.substring(2);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const RadialGradient(colors: [Color(0xFFFFF4EC), Color(0xFFFFE4D2)]),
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
        gradient: const RadialGradient(colors: [Color(0xFFFFF4EC), Color(0xFFFFE4D2)]),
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
