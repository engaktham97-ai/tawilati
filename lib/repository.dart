import 'package:flutter/foundation.dart';

import 'models.dart';

/// بيانات تجريبية في الذاكرة، تضيع عند إغلاق التطبيق. الأسعار أمثلة.
class Repository extends ChangeNotifier {
  static const areas = ['المنطقة ١', 'المنطقة ٢', 'المنطقة ٣'];
  static const types = ['مطعم', 'كافيه', 'ملاهي'];
  static const fees = {
    'المنطقة ١': 50,
    'المنطقة ٢': 80,
    'المنطقة ٣': 120,
  };
  static const tables = [
    TableSpot(1, 2, 'داخلي'),
    TableSpot(2, 4, 'داخلي'),
    TableSpot(3, 4, 'خارجي'),
    TableSpot(4, 6, 'خارجي'),
    TableSpot(5, 10, 'داخلي'),
  ];
  static const menus = {
    'مطعم': [
      MenuItem('حمص', 'مقبلات', 80),
      MenuItem('فتوش', 'مقبلات', 90),
      MenuItem('مشاوي مشكلة', 'وجبات', 450),
      MenuItem('شيش طاووق', 'وجبات', 300),
      MenuItem('كنافة', 'حلويات', 120, available: false),
    ],
    'كافيه': [
      MenuItem('قهوة عربية', 'مشروبات ساخنة', 50),
      MenuItem('كابتشينو', 'مشروبات ساخنة', 90),
      MenuItem('عصير برتقال', 'مشروبات باردة', 100),
      MenuItem('قطعة كيك', 'حلويات', 130),
      MenuItem('وافل', 'حلويات', 160, available: false),
    ],
    'ملاهي': [
      MenuItem('كوكتيل فواكه', 'مشروبات', 150),
      MenuItem('مشروب طاقة', 'مشروبات', 120),
      MenuItem('صحن مكسرات', 'ضيافة', 200),
      MenuItem('صحن فواكه', 'ضيافة', 250),
    ],
  };
  static const offers = {
    'مطعم': [Offer('عرض العائلة', 'مشاوي ومقبلات لأربعة أشخاص', 1400, 1700)],
    'كافيه': [Offer('عرض الصبح', 'قهوة مع قطعة كيك', 150, 180)],
    'ملاهي': [Offer('عرض السهرة', 'طاولة مع ضيافة لأربعة أشخاص', 900, 1100)],
  };

  static Venue sample(String name, String type, String area,
          {String phone = '', bool delivers = false}) =>
      Venue(
        name: name,
        type: type,
        area: area,
        phone: phone,
        menu: menus[type]!,
        offers: offers[type]!,
        tables: tables,
        deliveryFees: delivers ? fees : const {},
      );

  final List<Venue> venues = [
    sample('مطعم الدار', 'مطعم', areas[0], delivers: true),
    sample('كافيه الزاوية', 'كافيه', areas[1], delivers: true),
    sample('مشاوي الحارة', 'مطعم', areas[1], delivers: true),
    sample('قهوة المسا', 'كافيه', areas[0]),
    sample('ملاهي السهرة', 'ملاهي', areas[2]),
  ];

  /// الحجوزات والطلبات معاً بترتيب إرسالها.
  final List<Request> requests = [];
  User? user;
  final Set<Venue> favorites = {};

  // معايير البحث في الصفحة الرئيسية
  DateTime date = DateTime.now().add(const Duration(days: 1));
  int hour = 20;
  int guests = 2;

  static const hours = [13, 14, 15, 18, 19, 20, 21, 22];

  void search({DateTime? newDate, int? newHour, int? newGuests}) {
    date = newDate ?? date;
    hour = newHour ?? hour;
    guests = newGuests ?? guests;
    notifyListeners();
  }

  /// أقرب ثلاث ساعات فيها طاولة تكفي العدد المطلوب.
  List<int> freeHours(Venue venue) {
    final list = hours.where((h) {
      final time = DateTime(date.year, date.month, date.day, h);
      return time.isAfter(DateTime.now()) &&
          venue.tables.any(
              (t) => t.seats >= guests && !isTaken(venue, t, time));
    }).toList()
      ..sort((a, b) => (a - hour).abs().compareTo((b - hour).abs()));
    return list.take(3).toList()..sort();
  }

  void toggleFavorite(Venue venue) {
    if (!favorites.remove(venue)) favorites.add(venue);
    notifyListeners();
  }

  void rate(Request request, int stars) {
    request.stars = stars;
    notifyListeners();
  }

  String rating(Venue venue) {
    final rated =
        requests.where((r) => r.venue == venue && r.stars > 0).toList();
    if (rated.isEmpty) return 'جديد';
    final sum = rated.fold<int>(0, (total, r) => total + r.stars);
    return '★ ${(sum / rated.length).toStringAsFixed(1)} (${rated.length})';
  }

  int get nextNumber => 1001 + requests.length;

  bool isTaken(Venue venue, TableSpot table, DateTime time) =>
      requests.whereType<Booking>().any((b) =>
          b.venue == venue &&
          b.table.number == table.number &&
          b.time == time &&
          b.status != BookingStatus.rejected &&
          b.status != BookingStatus.cancelled);

  void login(User value) {
    user = value;
    notifyListeners();
  }

  void logout() {
    user = null;
    requests.clear();
    favorites.clear();
    notifyListeners();
  }

  void add(Request request) {
    requests.add(request);
    notifyListeners();
  }

  void setStatus(Request request, BookingStatus status) {
    request.status = status;
    notifyListeners();
  }

  void addVenue(Venue venue) {
    venues.add(venue);
    notifyListeners();
  }

  void toggle(Venue venue) {
    venue.active = !venue.active;
    notifyListeners();
  }
}
