import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:flutter/foundation.dart';

import 'coffee_infinity.dart';
import 'models.dart';

/// الحجوزات والطلبات في Firestore. الأماكن ما زالت أمثلة داخل التطبيق.
class Repository extends ChangeNotifier {
  static const areas = [
    'الحي الشمالي',
    'الحي الشرقي',
    'الحي الجنوبي',
    'الحريك',
    'دير السلط',
    'مليحة العطش',
    'الصورة',
    'ناحتة',
    'المليحة الغربية',
    'علما',
    'المليحة الشرقية',
    'نامر',
    'الكرك',
    'الخربة',
    'أزرع',
  ];
  static const types = ['مطعم', 'كافيه', 'ملاهي'];
  static const fees = {
    'الحي الشمالي': 50,
    'الحي الشرقي': 70,
    'الحي الجنوبي': 70,
    'الحريك': 120,
    'دير السلط': 120,
    'مليحة العطش': 30,
    'الصورة': 200,
    'ناحتة': 200,
    'المليحة الغربية': 200,
    'علما': 300,
    'المليحة الشرقية': 300,
    'نامر': 300,
    'الكرك': 300,
    'الخربة': 400,
    'أزرع': 400,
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
          {String phone = '', bool delivers = false, String shamCash = ''}) =>
      Venue(
        name: name,
        type: type,
        area: area,
        phone: phone,
        menu: menus[type]!,
        offers: offers[type]!,
        tables: tables,
        deliveryFees: delivers ? fees : const {},
        shamCash: shamCash,
      );

  final List<Venue> venues = [coffeeInfinity(fees)];

  /// الحجوزات والطلبات معاً بترتيب إرسالها.
  final List<Request> requests = [];
  User? user;
  String? homeArea; // منطقة الزبون
  static const testShamCash = 'TEST-ACCOUNT';

  void chooseArea(String? area) {
    homeArea = area;
    notifyListeners();
  }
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

  @override
  void dispose() {
    _requestsSub?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void toggleFavorite(Venue venue) {
    if (!favorites.remove(venue)) favorites.add(venue);
    notifyListeners();
  }

  Future<void> writeReview(Request request, String text) async {
    try {
      await _db.collection('requests').doc(request.id).update({'review': text});
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> rate(Request request, int stars) async {
    try {
      await _db.collection('requests').doc(request.id).update({'stars': stars});
    } catch (e) {
      _fail(e);
    }
  }

  String rating(Venue venue) {
    final rated =
        requests.where((r) => r.venue == venue && r.stars > 0).toList();
    if (rated.isEmpty) return 'جديد';
    final sum = rated.fold<int>(0, (total, r) => total + r.stars);
    return '★ ${(sum / rated.length).toStringAsFixed(1)} (${rated.length})';
  }

  String? uid;
  bool isAdmin = false;
  String? problem; // مشكلة اتصال تظهر للمستخدم
  final Set<String> _slots = {};
  final Map<String, Map<String, dynamic>> _menus = {};
  final ValueNotifier<int> newRequests = ValueNotifier(0); // تنبيه المدير
  bool _loaded = false;

  /// المينيو بعد تعديلات المدير المحفوظة في Firestore.
  List<MenuItem> menuOf(Venue venue) {
    final edit = _menus[venue.name] ?? const {};
    final prices = edit['prices'] as Map? ?? const {};
    final off = edit['off'] as Map? ?? const {};
    final added = edit['added'] as Map? ?? const {};
    final all = [
      ...venue.menu,
      for (final e in added.entries) MenuItem(e.key, e.value, 0),
    ];
    return [
      for (final i in all)
        MenuItem(i.name, i.category, prices[i.name] ?? i.price,
            available: off.containsKey(i.name) ? off[i.name] != true : i.available),
    ];
  }

  Future<String?> _editMenu(Venue venue, Map<String, Object> data) async {
    try {
      await _db
          .collection('menus')
          .doc(venue.name.replaceAll('/', '-'))
          .set(data, SetOptions(merge: true))
          .timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انحفظ: $e';
    }
  }

  Future<String?> setPrice(Venue venue, String item, int price) =>
      _editMenu(venue, {
        'prices': {item: price}
      });

  Future<String?> setSoldOut(Venue venue, String item, bool soldOut) =>
      _editMenu(venue, {
        'off': {item: soldOut}
      });

  Future<String?> addItem(Venue venue, String item, String category) =>
      _editMenu(venue, {
        'added': {item: category}
      });
  final List<StreamSubscription<Object?>> _subs = [];
  StreamSubscription<Object?>? _requestsSub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  int get nextNumber => DateTime.now().millisecondsSinceEpoch % 1000000;

  String _slotId(Venue venue, TableSpot table, DateTime time) =>
      '${venue.name.replaceAll('/', '-')}_${time.millisecondsSinceEpoch}_${table.number}';

  Future<void> connect() async {
    try {
      final auth = FirebaseAuth.instance;
      final account =
          auth.currentUser ?? (await auth.signInAnonymously()).user!;
      uid = account.uid;
      if (account.email != null) {
        final parts = (account.displayName ?? '').split('\n');
        user = User(parts.first, parts.length > 1 ? parts[1] : '');
      }
      problem = null;
      _subs.add(_db.collection('slots').snapshots().listen((s) {
        _slots
          ..clear()
          ..addAll(s.docs.map((d) => d.id));
        notifyListeners();
      }, onError: _fail));
      _subs.add(_db.collection('menus').snapshots().listen((s) {
        _menus
          ..clear()
          ..addEntries(s.docs.map((d) => MapEntry(d.id, d.data())));
        notifyListeners();
      }, onError: _fail));
      _subs.add(_db.collection('admins').doc(uid).snapshots().listen((d) {
        isAdmin = d.exists;
        _listenRequests();
      }, onError: _fail));
    } catch (e) {
      _fail(e);
    }
    notifyListeners();
  }

  void _fail(Object error) {
    problem = 'تعذّر الاتصال بقاعدة البيانات: $error';
    notifyListeners();
  }

  void _listenRequests() {
    _requestsSub?.cancel();
    _loaded = false;
    Query<Map<String, dynamic>> query = _db.collection('requests');
    if (!isAdmin) query = query.where('uid', isEqualTo: uid);
    _requestsSub = query.snapshots().listen((s) {
      final docs = s.docs.toList()
        ..sort((a, b) => (a.data()['created'] as int)
            .compareTo(b.data()['created'] as int));
      requests
        ..clear()
        ..addAll(docs.map((d) => _read(d.id, d.data())));
      if (_loaded &&
          isAdmin &&
          s.docChanges.any((c) => c.type == DocumentChangeType.added)) {
        newRequests.value++;
      }
      _loaded = true;
      problem = null;
      notifyListeners();
    }, onError: _fail);
  }

  Request _read(String id, Map<String, dynamic> m) {
    final venue = venues.firstWhere(
      (v) => v.name == m['venue'],
      orElse: () => Venue(name: m['venue'], type: m['type'], area: m['area']),
    );
    final Request request;
    if (m['kind'] == 'booking') {
      request = Booking(
        number: m['number'],
        venue: venue,
        name: m['name'],
        phone: m['phone'],
        note: m['note'],
        time: (m['time'] as Timestamp).toDate(),
        guests: m['guests'],
        table: TableSpot(m['table'], m['seats'], m['place']),
        occasion: m['occasion'],
      );
    } else {
      request = Order(
        number: m['number'],
        venue: venue,
        name: m['name'],
        phone: m['phone'],
        note: m['note'],
        lines: [
          for (final l in m['lines'] as List)
            OrderLine(
                l['name'], l['price'], l['quantity'], l['note'] ?? ''),
        ],
        area: m['deliveryArea'],
        address: m['address'],
        fee: m['fee'],
        paymentRef: m['paymentRef'] ?? '',
      );
    }
    request.id = id;
    request.stars = m['stars'] ?? 0;
    request.review = m['review'] ?? '';
    request.status = BookingStatus.values.byName(m['status']);
    return request;
  }

  Map<String, Object?> _write(Request r) => {
        'uid': uid,
        'created': DateTime.now().millisecondsSinceEpoch,
        'number': r.number,
        'venue': r.venue.name,
        'type': r.venue.type,
        'area': r.venue.area,
        'name': r.name,
        'phone': r.phone,
        'note': r.note,
        'status': r.status.name,
        if (r is Booking) ...{
          'kind': 'booking',
          'time': Timestamp.fromDate(r.time),
          'guests': r.guests,
          'table': r.table.number,
          'seats': r.table.seats,
          'place': r.table.place,
          'occasion': r.occasion,
        },
        if (r is Order) ...{
          'kind': 'order',
          'deliveryArea': r.area,
          'address': r.address,
          'fee': r.fee,
          'paymentRef': r.paymentRef,
          'lines': [
            for (final l in r.lines)
              {
                'name': l.name,
                'price': l.price,
                'quantity': l.quantity,
                'note': l.note,
              },
          ],
        },
      };

  bool isTaken(Venue venue, TableSpot table, DateTime time) =>
      _slots.contains(_slotId(venue, table, time));

  void login(User value) {
    user = value;
    notifyListeners();
  }

  /// حساب جديد. يربط الحساب بالجهاز الحالي فيبقى المعرّف نفسه.
  Future<String?> register(
      String name, String phone, String email, String password) async {
    try {
      final auth = FirebaseAuth.instance;
      final current = auth.currentUser ?? (await auth.signInAnonymously()).user!;
      final result = await current.linkWithCredential(
          EmailAuthProvider.credential(email: email, password: password));
      await result.user!.updateDisplayName('$name\n$phone');
      user = User(name, phone);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e);
    } catch (e) {
      return 'ما زبط: $e';
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);
      await _restart();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e);
    } catch (e) {
      return 'ما زبط: $e';
    }
  }

  Future<String> resetPassword(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      return 'إذا كان الإيميل مسجّل، بتوصلك رسالة لتغيير كلمة السر';
    } on FirebaseAuthException catch (e) {
      return _authMessage(e);
    }
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return 'هالإيميل مسجّل من قبل، اختار «تسجيل الدخول»';
      case 'invalid-email':
        return 'الإيميل مكتوب غلط';
      case 'weak-password':
        return 'كلمة السر ضعيفة، 6 أحرف على الأقل';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'الإيميل أو كلمة السر غلط';
      case 'operation-not-allowed':
        return 'الدخول بالإيميل لسا مو مفعّل بـ Firebase';
      case 'network-request-failed':
        return 'ما في إنترنت';
      default:
        return 'ما زبط: ${e.code}';
    }
  }

  Future<void> _restart() async {
    await _requestsSub?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    requests.clear();
    favorites.clear();
    isAdmin = false;
    uid = null;
    user = null;
    await connect();
  }

  Future<void> logout() async {
    user = null;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await _restart();
  }

  /// يرسل الحجز أو الطلب. يعيد رسالة خطأ أو null عند النجاح.
  Future<String?> add(Request request) async {
    if (uid == null) await connect();
    if (uid == null) return 'ما في اتصال. تأكد من الإنترنت وجرّب مرة تانية';
    final doc = _db.collection('requests').doc();
    try {
      // المعاملة تفشل بدون إنترنت ولا تُرسل لاحقاً
      final taken = await _db.runTransaction<bool>((tx) async {
        if (request is Booking) {
          final slot = _db
              .collection('slots')
              .doc(_slotId(request.venue, request.table, request.time));
          if ((await tx.get(slot)).exists) return true;
          tx.set(slot, {'uid': uid});
        }
        tx.set(doc, _write(request));
        return false;
      }).timeout(const Duration(seconds: 20));
      return taken ? 'هالطاولة انحجزت قبل شوي، اختر غيرها' : null;
    } catch (e) {
      return 'ما انبعت: $e';
    }
  }

  Future<void> setStatus(Request request, BookingStatus status) async {
    try {
      final batch = _db.batch()
        ..update(_db.collection('requests').doc(request.id),
            {'status': status.name});
      if (request is Booking &&
          (status == BookingStatus.rejected ||
              status == BookingStatus.cancelled)) {
        batch.delete(_db
            .collection('slots')
            .doc(_slotId(request.venue, request.table, request.time)));
      }
      await batch.commit();
    } catch (e) {
      _fail(e);
    }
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
