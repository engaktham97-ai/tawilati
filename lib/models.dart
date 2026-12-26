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
  String type; // مطعم أو كافيه أو ملاهي
  String area;
  String phone;
  final List<MenuItem> menu;
  final List<Offer> offers;
  final List<TableSpot> tables;

  /// تكلفة التوصيل لكل منطقة. فارغة تعني لا يوجد توصيل.
  Map<String, int> deliveryFees;

  /// حساب شام كاش للمكان. فارغ يعني الدفع نقداً فقط.
  String shamCash;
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
    this.shamCash = '',
    this.active = true,
  });
}

enum BookingStatus { pending, confirmed, rejected, cancelled, onTheWay, delivered }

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
      case BookingStatus.onTheWay:
        return 'بالطريق إليك';
      case BookingStatus.delivered:
        return 'تم التوصيل';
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
  String review = ''; // تقييم مكتوب
  String reason = ''; // سبب الرفض
  bool noShow = false; // الزبون ما حضر
  String stage = ''; // مراحل الدليفري: picked ثم arrived

  String get statusText {
    if (noShow) return 'ما حضر';
    if (status == BookingStatus.confirmed && stage == 'picked') {
      return 'الدليفري استلم الطلب';
    }
    if (status == BookingStatus.onTheWay && stage == 'arrived') {
      return 'الدليفري وصل';
    }
    if (status == BookingStatus.rejected && reason.isNotEmpty) {
      return '${status.label}: $reason';
    }
    return status.label;
  }
  String uid = ''; // صاحب الطلب
  bool adminHidden = false; // المدير شاله من سجله
  int created = 0; // وقت الإرسال بالملّي ثانية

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
        ['الساعة', clockOf(time)],
        ['الأشخاص', '$guests'],
        ['الطاولة', 'رقم ${table.number} - ${table.place}'],
        ['المناسبة', occasion],
      ];
}

/// مستلم الطلب وعنوانه، منفصلين عن صاحب الحساب.
class Recipient {
  final bool forOther;
  final String name, phone, governorate, city, neighborhood, details;
  final String building, floor, courierNote, giftMessage;
  final bool hideSender;
  const Recipient({
    required this.forOther,
    required this.name,
    required this.phone,
    required this.governorate,
    required this.city,
    this.neighborhood = '',
    required this.details,
    this.building = '',
    this.floor = '',
    this.courierNote = '',
    this.giftMessage = '',
    this.hideSender = false,
  });
}

class OrderLine {
  final String name;
  final int price;
  final int quantity;
  final String note;
  const OrderLine(this.name, this.price, this.quantity, [this.note = '']);
  int get total => price * quantity;
}

class Order extends Request {
  final List<OrderLine> lines;
  final String area;
  final String address;
  int fee;

  /// رقم عملية شام كاش. فارغ يعني الدفع نقداً.
  final String paymentRef;

  /// رابط موقع الزبون على الخريطة. فارغ إذا لم يرسله.
  final String location;

  String driver = ''; // معرّف سائق التوصيل
  String driverName = '';

  Recipient? recipient; // فارغ بالطلبات القديمة
  bool hasVoice = false; // وصف العنوان بالصوت
  String voice = ''; // التسجيل وقت الإرسال

  /// مين منتصل فيه ومنسلّمه.
  String get contactName => recipient?.name ?? name;
  String get contactPhone => recipient?.phone ?? phone;

  // محاسبة التوصيل، بتنحفظ مع الطلب وما بتتغير بعدها
  bool priced = false; // الأجرة انحددت
  bool legacy = false; // طلب قديم ما بده موافقة على الأجرة
  String feeState = ''; // offered ثم approved
  double km = 0;
  int minutes = 0;
  int zone = 0;
  int courierDue = 0;
  int appFee = 0;

  bool get ready => legacy || feeState == 'approved';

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
    this.paymentRef = '',
    this.location = '',
  }) : super(number, venue, name, phone, note);

  int get subtotal => lines.fold(0, (sum, l) => sum + l.total);
  int get total => subtotal + fee;

  @override
  String get title => 'طلب توصيل';

  @override
  List<List<String>> get details => [
        for (final l in lines)
          [
            '${l.quantity} × ${l.name}${l.note.isEmpty ? '' : ' (${l.note})'}',
            priceText(l.total)
          ],
        ['المنطقة', area],
        ['العنوان', address],
        if (recipient case final r?) ...[
          ['نوع التوصيل', r.forOther ? 'لشخص تاني' : 'لصاحب الطلب'],
          if (r.forOther) ['المستلم', r.name],
          if (r.forOther) ['هاتف المستلم', r.phone],
          if (r.courierNote.isNotEmpty) ['ملاحظة للمندوب', r.courierNote],
          if (r.giftMessage.isNotEmpty) ['رسالة الهدية', r.giftMessage],
          if (r.hideSender) ['اسم المرسل', 'ما بينذكر للمستلم'],
        ],
        if (fee > 0 || priced) ['المجموع', money(subtotal)],
        if (fee > 0 || priced)
          ['أجرة التوصيل', fee == 0 ? 'مجاني' : money(fee)],
        if (!priced && !legacy) ['أجرة التوصيل', 'بيحددها المطعم'],
        if (km > 0) ['مسافة الطريق', '${km.toStringAsFixed(1)} كم'],
        if (minutes > 0) ['وقت الوصول التقريبي', '$minutes دقيقة'],
        ['الإجمالي', money(total)],
        if (paymentRef.isEmpty) ['الدفع', 'نقداً عند الاستلام'],
        if (paymentRef.isNotEmpty) ...[
          ['الدفع', 'شام كاش'],
          ['رقم العملية', paymentRef],
        ],
      ];
}

class User {
  final String name;
  final String phone;
  const User(this.name, this.phone);
}

String formatDate(DateTime t) => '${t.year}/${t.month}/${t.day}';

/// الوقت بصيغة 1:05 م.
String clockOf(DateTime t) =>
    '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'ص' : 'م'}';

String money(int value) => '$value ل.س';

String priceText(int value) => value == 0 ? 'حسب المحل' : money(value);
