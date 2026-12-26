/// حساب أجرة التوصيل. نفس المعادلة موجودة بقواعد Firestore للتحقق.
class DeliverySettings {
  final List<int> zones; // لكل شريحة: حد الكيلومتر، أجرة الزبون، مستحق المندوب
  final int roadPercent; // مسافة الطريق = الخط المستقيم × هالنسبة
  final int adjustLimit; // أقصى زيادة أو نقصان لصاحب المحل
  final int minOrder;
  final int freeOver; // توصيل مجاني فوق هالمبلغ، صفر يعني بدون
  final bool freeAll; // عرض توصيل مجاني على حساب ريفو
  final int appPercent; // عمولة ريفو من أجرة التوصيل

  const DeliverySettings({
    this.zones = const [3, 0, 0, 6, 50, 50, 10, 100, 100],
    this.roadPercent = 130,
    this.adjustLimit = 25,
    this.minOrder = 0,
    this.freeOver = 0,
    this.freeAll = false,
    this.appPercent = 0,
  });

  static DeliverySettings fromMap(Map<String, dynamic>? m) {
    const d = DeliverySettings();
    if (m == null) return d;
    int number(String key, int other) => m[key] is int ? m[key] as int : other;
    final z = m['zones'];
    return DeliverySettings(
      zones: z is List &&
              z.isNotEmpty &&
              z.length % 3 == 0 &&
              z.every((x) => x is int)
          ? List<int>.from(z)
          : d.zones,
      roadPercent: number('roadPercent', d.roadPercent),
      adjustLimit: number('adjustLimit', d.adjustLimit),
      minOrder: number('minOrder', d.minOrder),
      freeOver: number('freeOver', d.freeOver),
      freeAll: m['freeAll'] == true,
      appPercent: number('appPercent', d.appPercent),
    );
  }

  Map<String, Object> toMap() => {
        'zones': zones,
        'roadPercent': roadPercent,
        'adjustLimit': adjustLimit,
        'minOrder': minOrder,
        'freeOver': freeOver,
        'freeAll': freeAll,
        'appPercent': appPercent,
      };

  int get count => zones.length ~/ 3;
}

class Quote {
  final double km; // مسافة الطريق التقديرية
  final int zone;
  final int fee; // يدفعها الزبون
  final int courierDue;
  final int appFee; // موجبة: عمولة ريفو، سالبة: مساهمتها
  final String freeBy; // revo أو venue أو فارغ
  const Quote(this.km, this.zone, this.fee, this.courierDue, this.appFee,
      this.freeBy);
}

/// يرجع null إذا المكان برّا نطاق التوصيل.
Quote? quoteFor(DeliverySettings s, double straightKm, int subtotal,
    {int? venueMax, int adjust = 0, bool venueFree = false}) {
  final km = straightKm * s.roadPercent / 100;
  if (venueMax != null && km > venueMax) return null;
  for (var i = 0; i < s.count; i++) {
    // آخر شريحة بتشمل كل المسافات الأبعد
    if (km > s.zones[i * 3] && i < s.count - 1) continue;
    final base = s.zones[i * 3 + 1];
    final changed = base + adjust.clamp(-s.adjustLimit, s.adjustLimit);
    final price = base == 0 || changed < 0 ? 0 : changed;
    final due = s.zones[i * 3 + 2];
    final freeBy = s.freeAll
        ? 'revo'
        : venueFree || (s.freeOver > 0 && subtotal >= s.freeOver)
            ? 'venue'
            : '';
    final fee = freeBy.isEmpty ? price : 0;
    final appFee = freeBy == 'revo' ? -due : fee * s.appPercent ~/ 100;
    return Quote(km, i, fee, due, appFee, freeBy);
  }
  return null;
}
