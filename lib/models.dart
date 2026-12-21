class MenuItem {
  final String name;
  final String category;
  final int price;
  final bool available;
  const MenuItem(this.name, this.category, this.price, {this.available = true});
}

class Offer {
  final String title;
  final String details;
  final int price;
  final int oldPrice;
  const Offer(this.title, this.details, this.price, this.oldPrice);
}

class TableSpot {
  final int number;
  final int seats;
  final String place; // داخلي أو خارجي
  const TableSpot(this.number, this.seats, this.place);
}

class Venue {
  final String name;
  final String type; // مطعم أو كافيه أو ملاهي
  final String area;
  final String phone;
  final List<MenuItem> menu;
  final List<Offer> offers;
  final List<TableSpot> tables;

  /// تكلفة التوصيل لكل منطقة. فارغة تعني لا يوجد توصيل.
  final Map<String, int> deliveryFees;
  bool active;

  Venue({
    required this.name,
    required this.type,
    required this.area,
    this.phone = '',
    this.menu = const [],
    this.offers = const [],
    this.tables = const [],
    this.deliveryFees = const {},
    this.active = true,
  });
}

enum BookingStatus { pending, confirmed, rejected, cancelled }

extension BookingStatusLabel on BookingStatus {
  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'بانتظار التأكيد';
      case BookingStatus.confirmed:
        return 'مؤكد';
      case BookingStatus.rejected:
        return 'مرفوض';
      case BookingStatus.cancelled:
        return 'ملغى';
    }
  }
}

/// الحجز وطلب التوصيل يشتركان برقم وزبون وحالة.
abstract class Request {
  final int number;
  final Venue venue;
  final String name;
  final String phone;
  final String note;
  BookingStatus status = BookingStatus.pending;
  int stars = 0; // تقييم الزبون، صفر يعني لم يقيّم
  String id = ''; // معرّف المستند في قاعدة البيانات

  Request(this.number, this.venue, this.name, this.phone, this.note);

  String get title;

  /// سطور التفاصيل: العنوان ثم القيمة.
  List<List<String>> get details;
}

class Booking extends Request {
  final DateTime time;
  final int guests;
  final TableSpot table;
  final String occasion;

  Booking({
    required int number,
    required Venue venue,
    required String name,
    required String phone,
    required String note,
    required this.time,
    required this.guests,
    required this.table,
    required this.occasion,
  }) : super(number, venue, name, phone, note);

  @override
  String get title => 'حجز طاولة';

  @override
  List<List<String>> get details => [
        ['التاريخ', formatDate(time)],
        ['الساعة', '${time.hour}:00'],
        ['الأشخاص', '$guests'],
        ['الطاولة', 'رقم ${table.number} - ${table.place}'],
        ['المناسبة', occasion],
      ];
}

class OrderLine {
  final String name;
  final int price;
  final int quantity;
  const OrderLine(this.name, this.price, this.quantity);
  int get total => price * quantity;
}

class Order extends Request {
  final List<OrderLine> lines;
  final String area;
  final String address;
  final int fee;

  Order({
    required int number,
    required Venue venue,
    required String name,
    required String phone,
    required String note,
    required this.lines,
    required this.area,
    required this.address,
    required this.fee,
  }) : super(number, venue, name, phone, note);

  int get subtotal => lines.fold(0, (sum, l) => sum + l.total);
  int get total => subtotal + fee;

  @override
  String get title => 'طلب توصيل';

  @override
  List<List<String>> get details => [
        for (final l in lines) ['${l.quantity} × ${l.name}', money(l.total)],
        ['المنطقة', area],
        ['العنوان', address],
        ['المجموع', money(subtotal)],
        ['التوصيل', money(fee)],
        ['الإجمالي', money(total)],
        ['الدفع', 'نقداً عند الاستلام'],
      ];
}

class User {
  final String name;
  final String phone;
  const User(this.name, this.phone);
}

String formatDate(DateTime t) => '${t.year}/${t.month}/${t.day}';

String money(int value) => '$value ل.س';
