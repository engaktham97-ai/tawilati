import 'package:flutter/material.dart';

import 'anim.dart';
import 'appearance.dart';
import 'photos.dart';

const bg = Color(0xFF0B0E14);
const bg2 = Color(0xFF11151F);
const cardColor = Color(0xFF171A21);
const line = Color(0xFF272A31);
const fg = Color(0xFFF8FAFC);
const muted = Color(0xFF94A3B8);
const success = Color(0xFF22C55E);
const warning = Color(0xFFF59E0B);
const danger = Color(0xFFEF4444);
const brand = Color(0xFF2C2614);
const gold = Color(0xFFD4AF37);

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Plex',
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

/// نيون الأزرار: وهج ذهبي ضيق ساطع وحوله هالة أوسع.
const neonShadow = [
  BoxShadow(color: Color(0x80E5C158), blurRadius: 6),
  BoxShadow(color: Color(0x4DD4AF37), blurRadius: 16),
];

/// البطاقات وهجها أخف حتى تبقى الأزرار هي البارزة.
const cardGlow = [BoxShadow(color: Color(0x38D4AF37), blurRadius: 18)];
const neonColor = Color(0xFFE5C158);
const neonEdge = Color(0x73D4AF37); // حافة البطاقات
const neonSide = BorderSide(color: neonColor, width: 1.2);

/// وهج حول رسمة الأيقونة نفسها.
const neonIcon = [
  Shadow(color: Color(0xCCE5C158), blurRadius: 6),
  Shadow(color: Color(0x66D4AF37), blurRadius: 14),
];

BoxDecoration cardBox() => BoxDecoration(
      // تعبئة زجاجية: أبيض بشفافية 0.05 فوق الخلفية
      gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1B1E26), Color(0xFF15181F)]),
      border: Border.all(color: neonEdge),
      borderRadius: BorderRadius.circular(20),
      boxShadow: cardGlow,
    );

const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFE5C158), Color(0xFFB88A22)]);

/// مكان الصورة إلى حين توفر صور المطاعم.
class Picture extends StatelessWidget {
  final String name;
  final bool big;
  const Picture(this.name, {super.key, this.big = false});

  @override
  Widget build(BuildContext context) =>
      Photo(photoId(name),
          fallback: name == 'Coffee infinity' ? cover() : letter(context));

  Widget cover() => KeepColors(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
              big ? 'assets/cover_coffee.jpg' : 'assets/cover_coffee_square.jpg',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity),
        ),
      );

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
