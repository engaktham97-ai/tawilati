import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'appearance.dart';
import 'coffee_infinity.dart';
import 'delivery.dart';
import 'models.dart';
import 'verification.dart';

/// الحجوزات والطلبات في Firestore. الأماكن ما زالت أمثلة داخل التطبيق.
class Repository extends ChangeNotifier {
  static const types = ['مطعم', 'كافيه', 'متجر', 'فندق', 'ملاهي', 'هدايا'];
  static const fees = {'توصيل': 0}; // فارغة تعني لا يوجد توصيل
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
  String? ownedVenue; // المكان المربوط بصاحب المحل
  final Map<String, Map<String, dynamic>> _venueDocs = {};
  final Map<String, Map<String, dynamic>> _all = {}; // كل الطلبات للمدير أو طلباتي
  final Map<String, Map<String, dynamic>> _owned = {}; // طلبات مكاني
  StreamSubscription<Object?>? _ownedSub;
  bool isDriver = false;
  final Map<String, Map<String, dynamic>> _delivery = {}; // طلبات أوصلها
  StreamSubscription<Object?>? _deliverySub;

  Map<String, dynamic>? verification; // طلب توثيقي
  final Map<String, Map<String, dynamic>> _badges = {};

  String get verifyRole => ownedVenue != null
      ? 'merchant'
      : isDriver
          ? 'driver'
          : 'customer';

  /// نوع علامة التوثيق لحساب، أو null.
  String? badgeOf(String id) {
    if (isAdmin && id == uid) return 'admin';
    final badge = _badges[id];
    return badge?['verified'] == true ? badge!['kind'] as String? : null;
  }

  String? get myBadge => uid == null ? null : badgeOf(uid!);

  bool venueVerified(String venue) => _badges.values.any((b) =>
      b['verified'] == true && b['kind'] == 'merchant' && b['venue'] == venue);

  /// صورة الحساب، بتنحفظ على التلفون وعلى الحساب.
  Future<String?> setPhoto(String data) async {
    await setAvatar(data);
    if (user == null || uid == null) return null;
    try {
      await _db
          .collection('profiles')
          .doc(uid)
          .set({'data': data}).timeout(const Duration(seconds: 30));
      return null;
    } catch (_) {
      return 'انحفظت الصورة على تلفونك بس';
    }
  }

  Stream<List<Map<String, dynamic>>> drivers() => _db
      .collection('drivers')
      .snapshots()
      .map((s) => [for (final d in s.docs) {...d.data(), 'id': d.id}]);

  Future<String?> addDriver(String id, String name, String phone) =>
      _save('drivers', id, {'name': name, 'phone': phone});

  Future<void> removeDriver(String id) async {
    try {
      await _db.collection('drivers').doc(id).delete();
    } catch (e) {
      _fail(e);
    }
  }

  Future<String?> hideForAdmin(Request request) async {
    try {
      await _db
          .collection('requests')
          .doc(request.id)
          .update({'adminHidden': true}).timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انحذف: $e';
    }
  }

  Future<String?> assignDriver(Order order, String id, String name) async {
    try {
      await _db.collection('requests').doc(order.id).update(
          {'driver': id, 'driverName': name}).timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انبعت: $e';
    }
  }

  void _listenDelivery() {
    _deliverySub?.cancel();
    _delivery.clear();
    if (!isDriver) return _rebuild();
    _deliverySub = _watch(
        _db.collection('requests').where('driver', isEqualTo: uid), _delivery,
        alert: () => true);
  }

  List<Request> get myRequests =>
      requests.where((r) => r.uid == uid).toList();
  List<Request> get managedRequests => isAdmin
      ? requests
      : requests.where((r) => r.venue.name == ownedVenue).toList();
  bool get manages => managedVenues.isNotEmpty;
  List<Venue> get managedVenues => isAdmin
      ? venues
      : venues.where((v) => v.name == ownedVenue).toList();

  /// الأماكن المضافة محفوظة في Firestore وتظهر عند الجميع.
  void _applyVenues() {
    for (final e in _venueDocs.entries) {
      final m = e.value;
      var found = venues.where((v) => v.name == e.key);
      if (found.isEmpty) {
        if (m['type'] == null) continue;
        venues.add(Venue(
          name: e.key,
          type: m['type'],
          area: m['area'] ?? '',
          phone: m['phone'] ?? '',
          tables: tables,
          deliveryFees: m['delivers'] == true ? fees : const {},
          shamCash: m['shamCash'] ?? '',
        ));
        found = venues.where((v) => v.name == e.key);
      }
      // تعديلات المدير على معلومات المحل بتوصل للكل
      final venue = found.first;
      venue.type = m['type'] ?? venue.type;
      venue.area = m['area'] ?? venue.area;
      venue.phone = m['phone'] ?? venue.phone;
      if (m['delivers'] is bool) {
        venue.deliveryFees = m['delivers'] == true ? fees : const {};
      }
      venue.active = m['active'] ?? true;
    }
    _rebuild();
  }

  Future<String?> _save(
      String collection, String id, Map<String, Object> data) async {
    try {
      await _db
          .collection(collection)
          .doc(id)
          .set(data, SetOptions(merge: true))
          .timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انحفظ: $e';
    }
  }

  Future<String?> addVenue(String name, String type, String area, String phone,
      String shamCash, bool delivers) {
    return _save('venues', name.replaceAll('/', '-'), {
      'type': type,
      'area': area,
      'phone': phone,
      'shamCash': shamCash,
      'delivers': delivers,
      'active': true,
    });
  }

  Future<String?> saveVenue(String name,
          {required String type,
          required String area,
          required String phone,
          required bool delivers,
          required bool isNew}) =>
      _save('venues', name.replaceAll('/', '-'), {
        'type': type,
        'area': area,
        'phone': phone,
        'delivers': delivers,
        if (isNew) 'active': true,
      });

  Future<String?> setVenuePoint(Venue venue, double lat, double lng) =>
      _editMenu(venue, {'lat': lat, 'lng': lng});

  Future<String?> toggle(Venue venue) =>
      _save('venues', venue.name, {'active': !venue.active});

  Future<String?> sendMessage(
      String kind, String name, String phone, String text) async {
    if (uid == null) await connect();
    try {
      await _db.collection('messages').add({
        'uid': uid,
        'kind': kind,
        'name': name,
        'phone': phone,
        'text': text,
        'created': DateTime.now().millisecondsSinceEpoch,
      }).timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انبعت: $e';
    }
  }

  /// للمدير فقط، الأحدث أولاً.
  Stream<List<Map<String, dynamic>>> messages() => _db
      .collection('messages')
      .orderBy('created', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  Future<String?> setOwner(String ownerUid, Venue venue) =>
      _save('owners', ownerUid, {'venue': venue.name});

  /// أوقات الدوام [من، إلى]، أو null إذا لم تُحدد.
  List<int>? workingHours(Venue venue, [DateTime? day]) {
    final doc = _menus[venue.name];
    List<int>? saved(String from, String to) {
      final open = doc?[from];
      final close = doc?[to];
      return open is int && close is int ? [open, close] : null;
    }

    final known = _hours[venue.name];
    final general = saved('open', 'close');
    if ((day ?? DateTime.now()).weekday == DateTime.friday) {
      return saved('fopen', 'fclose') ?? known?.$2 ?? general;
    }
    return general ?? known?.$1;
  }

  /// دوام معروف: (كل الأيام، الجمعة). وما يحفظه صاحب المحل له الأولوية.
  static const _hours = {
    'Coffee infinity': ([12, 0], [14, 0])
  };

  bool isOpenAt(Venue venue, int h, [DateTime? day]) {
    final w = workingHours(venue, day);
    if (w == null || w[0] == w[1]) return true;
    return w[0] < w[1] ? h >= w[0] && h < w[1] : h >= w[0] || h < w[1];
  }

  Future<String?> setHours(Venue venue, int open, int close) =>
      _editMenu(venue, {'open': open, 'close': close});
  Future<String?> setFridayHours(Venue venue, int open, int close) =>
      _editMenu(venue, {'fopen': open, 'fclose': close});

  bool loading = true; // قبل وصول أول بيانات

  /// عروض المكان: الثابتة وما أضافه صاحب المحل.
  List<Offer> offersOf(Venue venue) {
    final extra = _menus[venue.name]?['offers'] as Map? ?? const {};
    return [
      ...venue.offers,
      for (final e in extra.entries)
        Offer(e.key, e.value['details'] ?? '', e.value['price'] ?? 0,
            e.value['old'] ?? 0),
    ];
  }

  Future<String?> addOffer(
          Venue venue, String title, String details, int price, int old) =>
      _editMenu(venue, {
        'offers': {
          title: {'details': details, 'price': price, 'old': old}
        }
      });

  Future<String?> removeOffer(Venue venue, String title) => _editMenu(venue, {
        'offers': {title: FieldValue.delete()}
      });

  // حالة المكان الفورية، يضبطها صاحبه من لوحة التحكم
  String shamCashCode(Venue venue) =>
      _menus[venue.name]?['shamCash'] as String? ?? venue.shamCash;
  Future<String?> setShamCashCode(Venue venue, String code) =>
      _editMenu(venue, {'shamCash': code});
  bool accepting(Venue venue) => _menus[venue.name]?['accepting'] != false;
  bool delivering(Venue venue) => _menus[venue.name]?['delivering'] != false;
  bool giftsOn(Venue venue) => _menus[venue.name]?['gifts'] == true;
  String aboutOf(Venue venue) =>
      _menus[venue.name]?['about'] as String? ?? _abouts[venue.name] ?? '';
  static const _abouts = {
    'Coffee infinity':
        'كافيه عصري وراقي بأجواء مريحة للقاءات والسهرات. بيتميّز بالمشروبات الساخنة (قهوة، كابتشينو، لاتيه، زهورات شامية) والمشروبات الباردة (آيس كوفي، موهيتو، ميلك شيك، عصائر)، وعنده كوكتيلات وحلويات وأراكيل.',
  };
  Future<String?> setAbout(Venue venue, String text) =>
      _editMenu(venue, {'about': text});
  List<String> servicesOf(Venue venue) => [
        for (final s in (_menus[venue.name]?['services'] as List? ??
            _services[venue.name] ??
            const []))
          '$s'
      ];

  /// خدمات معروفة، وما يحفظه صاحب المحل له الأولوية.
  static const _services = {
    'Coffee infinity': [
      'أراكيل',
      'تكييف',
      'جلسات داخلية',
      'جلسات خارجية',
      'جلسات عائلية',
      'واي فاي',
      'كهرباء دائمة',
      'شاشة مباريات',
      'موقف سيارات',
    ]
  };
  Future<String?> setServices(Venue venue, List<String> list) =>
      _editMenu(venue, {'services': list});
  String crowd(Venue venue) => _menus[venue.name]?['crowd'] as String? ?? '';
  Future<String?> setStatusFlag(Venue venue, String key, Object value) =>
      _editMenu(venue, {key: value});

  /// رابط موقع المكان على الخريطة، أو null إذا لم يُحفظ.
  String? mapLink(Venue venue) {
    final p = point(venue);
    return p == null ? null : 'https://maps.google.com/?q=${p.$1},${p.$2}';
  }

  /// مواقع معروفة، وموقع صاحب المحل المحفوظ له الأولوية.
  static const _places = {'Coffee infinity': (32.7530843, 36.3087409)};

  (double, double)? point(Venue venue) {
    final lat = _menus[venue.name]?['lat'];
    final lng = _menus[venue.name]?['lng'];
    return lat is num && lng is num
        ? (lat.toDouble(), lng.toDouble())
        : _places[venue.name];
  }

  DeliverySettings delivery = const DeliverySettings();

  Future<String?> saveDelivery(DeliverySettings s) =>
      _save('settings', 'delivery', s.toMap());

  int? venueMaxKm(Venue venue) {
    final v = _menus[venue.name]?['dzLimit'];
    return v is int && v > 0 ? v : null; // بدون حد: كل المناطق
  }

  int venueAdjust(Venue venue) {
    final v = _menus[venue.name]?['dzAdjust'];
    return v is int ? v : 0;
  }

  bool venueFree(Venue venue) => _menus[venue.name]?['dzFree'] == true;

  Future<String?> saveVenueZones(Venue venue, int km, int adjust, bool free) =>
      _editMenu(venue, {'dzLimit': km, 'dzAdjust': adjust, 'dzFree': free});

  (double, double)? parseLink(String link) {
    final parts = link.split('q=').last.split('&').first.split(',');
    if (link.isEmpty || parts.length != 2) return null;
    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    return lat == null || lng == null ? null : (lat, lng);
  }

  /// المسافة بخط مستقيم بين المكان ورابط موقع الزبون.
  double? kmTo(Venue venue, String link) {
    final p = point(venue);
    final to = parseLink(link);
    if (p == null || to == null) return null;
    return Geolocator.distanceBetween(p.$1, p.$2, to.$1, to.$2) / 1000;
  }

  String routeLink(Order order, double lat, double lng) {
    final p = point(order.venue);
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (p != null) 'origin': '${p.$1},${p.$2}',
      'destination': '$lat,$lng',
    }).toString();
  }

  /// المطعم بيكتب أجرة التوصيل، وبتنضاف على فاتورة الزبون.
  Future<String?> setFee(Order order, int fee) async {
    final appFee = fee * delivery.appPercent ~/ 100;
    try {
      await _db.collection('requests').doc(order.id).update({
        'fee': fee,
        'feeState': 'approved',
        'appFee': appFee,
        'courierDue': fee - appFee,
      }).timeout(const Duration(seconds: 15));
      order
        ..fee = fee
        ..feeState = 'approved'
        ..priced = true
        ..appFee = appFee
        ..courierDue = fee - appFee;
      return null;
    } catch (e) {
      return 'ما انحفظت الأجرة. تأكد إنك نشرت القواعد الجديدة';
    }
  }

  /// مسافة تقديرية إذا موقع الزبون فيه إحداثيات.
  double? roadKm(Order order) {
    final km = kmTo(order.venue, order.location);
    return km == null ? null : km * delivery.roadPercent / 100;
  }

  bool driverAvailable = false;

  bool get _delivering => requests.whereType<Order>().any((o) =>
      o.driver == uid &&
      (o.status == BookingStatus.onTheWay ||
          o.status == BookingStatus.confirmed && o.stage == 'picked'));

  Future<String?> setDriverState({bool? available, bool? busy}) async {
    try {
      await _db.collection('drivers').doc(uid).update({
        'available': available ?? driverAvailable,
        'busy': busy ?? _delivering,
      }).timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return 'ما انحفظت حالتك. تأكد من القواعد الجديدة';
    }
  }

  /// خطوة الدليفري: استلم، بالطريق، وصل، سلّم.
  Future<void> driverStep(Order order,
      {String? stage, BookingStatus? status}) async {
    try {
      await _db.collection('requests').doc(order.id).update({
        if (stage != null) 'stage': stage,
        if (status != null) 'status': status.name,
      }).timeout(const Duration(seconds: 15));
      if (isDriver && order.driver == uid) {
        await setDriverState(busy: status != BookingStatus.delivered);
      }
    } catch (e) {
      _fail(e);
    }
  }

  String? get email => FirebaseAuth.instance.currentUser?.email;

  Future<String?> updateProfile(String name, String phone) async {
    try {
      await FirebaseAuth.instance.currentUser!
          .updateDisplayName('$name\n$phone');
      user = User(name, phone);
      notifyListeners();
      return null;
    } catch (e) {
      return 'ما انحفظ: $e';
    }
  }

  Position? position; // موقع الزبون إذا سمح

  /// الموقع اللي أكده الزبون على الخريطة واسم مكانه. إله الأولوية على GPS.
  (double, double)? picked;
  String pickedName = '';

  Future<void> savePlace(double lat, double lng, String name) async {
    picked = (lat, lng);
    pickedName = name;
    notifyListeners();
    try {
      final store = await SharedPreferences.getInstance();
      await store.setDouble('placeLat', lat);
      await store.setDouble('placeLng', lng);
      await store.setString('placeName', name);
    } catch (_) {}
  }

  Future<void> loadPlace() async {
    try {
      final store = await SharedPreferences.getInstance();
      final lat = store.getDouble('placeLat');
      final lng = store.getDouble('placeLng');
      if (lat == null || lng == null) return;
      picked = (lat, lng);
      pickedName = store.getString('placeName') ?? '';
      notifyListeners();
    } catch (_) {}
  }
  final ValueNotifier<String?> news = ValueNotifier(null); // تغيّر حالة طلبي

  /// يقرأ الموقع إذا كان مسموحاً، بدون أن يطلب الإذن.
  Future<void> locate() async {
    if (!useLocation.value) {
      position = null;
      notifyListeners();
      return;
    }
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) return;
      position = await Geolocator.getLastKnownPosition() ?? position;
      notifyListeners();
      position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 20)));
      notifyListeners();
    } catch (_) {}
  }

  /// بعد المكان بالكيلومتر، أو null إذا لم يُعرف موقعه أو موقع الزبون.
  double? distanceKm(Venue venue) {
    final gps = position;
    final me = useLocation.value
        ? picked ?? (gps == null ? null : (gps.latitude, gps.longitude))
        : null;
    final p = point(venue);
    if (me == null || p == null) return null;
    return Geolocator.distanceBetween(me.$1, me.$2, p.$1, p.$2) /
        1000;
  }

  /// الأقرب أولاً، والأماكن بلا موقع في الآخر.
  List<Venue> nearest(Iterable<Venue> list) => list.toList()
    ..sort((a, b) => (distanceKm(a) ?? double.infinity)
        .compareTo(distanceKm(b) ?? double.infinity));

  /// يحفظ موقع التلفون الحالي كموقع المكان (المدير واقف فيه).
  Future<String?> saveVenueLocation(Venue venue) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 30)));
      return _editMenu(venue, {'lat': p.latitude, 'lng': p.longitude});
    } catch (_) {
      return 'ما قدرنا نحدد الموقع، شغّل GPS واسمح للتطبيق';
    }
  }

  /// إعادة الاشتراك بالبيانات (سحب للتحديث).
  Future<void> refresh() async {
    await _cancel();
    await connect();
    await Future<void>.delayed(const Duration(milliseconds: 900));
  }

  Future<void> _cancel() async {
    await _requestsSub?.cancel();
    await _ownedSub?.cancel();
    await _deliverySub?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  /// الحجوزات والطلبات معاً بترتيب إرسالها.
  final List<Request> requests = [];
  User? user;
  static const testShamCash = 'TEST-ACCOUNT';

  // المفضلة تُحفظ على التلفون بأسماء الأماكن
  final Set<String> _favorites = {};
  Set<Venue> get favorites =>
      venues.where((v) => _favorites.contains(v.name)).toSet();

  Future<void> loadFavorites() async {
    try {
      final store = await SharedPreferences.getInstance();
      _favorites.addAll(store.getStringList('favorites') ?? const []);
      notifyListeners();
    } catch (_) {}
  }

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
          isOpenAt(venue, h, date) &&
          venue.tables.any(
              (t) => t.seats >= guests && !isTaken(venue, t, time));
    }).toList()
      ..sort((a, b) => (a - hour).abs().compareTo((b - hour).abs()));
    return list.take(3).toList()..sort();
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  void toggleFavorite(Venue venue) {
    if (!_favorites.remove(venue.name)) _favorites.add(venue.name);
    notifyListeners();
    SharedPreferences.getInstance()
        .then((s) => s.setStringList('favorites', _favorites.toList()))
        .ignore();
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

  /// المينيو بعد تعديلات المدير المحفوظة في Firestore.
  List<MenuItem> menuOf(Venue venue) {
    final edit = _menus[venue.name] ?? const {};
    final prices = edit['prices'] as Map? ?? const {};
    final off = edit['off'] as Map? ?? const {};
    final added = edit['added'] as Map? ?? const {};
    final removed = edit['removed'] as Map? ?? const {};
    final all = {
      for (final i in venue.menu) i.name: i,
      for (final e in added.entries)
        '${e.key}': MenuItem('${e.key}', '${e.value}', 0),
    };
    return [
      for (final i in all.values)
        if (removed[i.name] != true)
          MenuItem(i.name, i.category, prices[i.name] ?? i.price,
              available: off.containsKey(i.name)
                  ? off[i.name] != true
                  : i.available),
    ];
  }

  /// أقسام المنيو: اللي ضافها المدير أولاً، وبعدين أقسام الأصناف.
  List<String> sectionsOf(Venue venue) => {
        for (final s in _menus[venue.name]?['sections'] as List? ?? const [])
          '$s',
        for (final i in menuOf(venue)) i.category,
      }.toList();

  Future<String?> addSection(Venue venue, String section) => _editMenu(venue, {
        'sections': FieldValue.arrayUnion([section])
      });

  Future<String?> removeSection(Venue venue, String section) {
    final items = {
      for (final i in menuOf(venue))
        if (i.category == section) i.name: true
    };
    return _editMenu(venue, {
      'sections': FieldValue.arrayRemove([section]),
      if (items.isNotEmpty) 'removed': items,
    });
  }

  Future<String?> removeItem(Venue venue, String item) => _editMenu(venue, {
        'removed': {item: true}
      });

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

  Future<String?> addItem(
          Venue venue, String item, String category, int price) =>
      _editMenu(venue, {
        'added': {item: category},
        'prices': {item: price},
        'removed': {item: false},
      });
  final List<StreamSubscription<Object?>> _subs = [];
  StreamSubscription<Object?>? _requestsSub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  int get nextNumber => DateTime.now().millisecondsSinceEpoch % 1000000;

  String _slotId(Venue venue, TableSpot table, DateTime time) =>
      '${venue.name.replaceAll('/', '-')}_${time.millisecondsSinceEpoch - time.millisecondsSinceEpoch % 3600000}_${table.number}';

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
      _subs.add(_db.collection('settings').doc('delivery').snapshots().listen(
          (d) {
        delivery = DeliverySettings.fromMap(d.data());
        notifyListeners();
      }, onError: (Object _) {}));
      _subs.add(_db.collection('menus').snapshots().listen((s) {
        _menus
          ..clear()
          ..addEntries(s.docs.map((d) => MapEntry(d.id, d.data())));
        loading = false;
        notifyListeners();
      }, onError: _fail));
      _subs.add(_db.collection('admins').doc(uid).snapshots().listen((d) {
        isAdmin = d.exists;
        _listenRequests();
      }, onError: _fail));
      // لا نوقف التطبيق إذا لم تُنشر القواعد الجديدة بعد
      _subs.add(_db.collection('badges').snapshots().listen((s) {
        _badges
          ..clear()
          ..addEntries(s.docs.map((d) => MapEntry(d.id, d.data())));
        notifyListeners();
      }, onError: (Object _) {}));
      _subs.add(_db.collection('verifications').doc(uid).snapshots().listen(
          (d) {
        verification = d.data();
        notifyListeners();
      }, onError: (Object _) {}));
      if (user != null) {
        _subs.add(_db.collection('profiles').doc(uid).snapshots().listen((d) {
          final data = d.data()?['data'] as String?;
          if (data != null) setAvatar(data);
        }, onError: (Object _) {}));
      }
      _subs.add(_db.collection('venues').snapshots().listen((s) {
        _venueDocs
          ..clear()
          ..addEntries(s.docs.map((d) => MapEntry(d.id, d.data())));
        _applyVenues();
      }, onError: (Object _) {}));
      _subs.add(_db.collection('owners').doc(uid).snapshots().listen((d) {
        ownedVenue = d.data()?['venue'] as String?;
        _listenOwned();
      }, onError: (Object _) {}));
      _subs.add(_db.collection('drivers').doc(uid).snapshots().listen((d) {
        isDriver = d.exists;
        driverAvailable = d.data()?['available'] == true;
        _listenDelivery();
      }, onError: (Object _) {}));
    } catch (e) {
      _fail(e);
    }
    notifyListeners();
  }

  void _fail(Object error) {
    loading = false;
    problem = 'تعذّر الاتصال بقاعدة البيانات: $error';
    notifyListeners();
  }

  void _listenRequests() {
    _requestsSub?.cancel();
    Query<Map<String, dynamic>> query = _db.collection('requests');
    if (!isAdmin) query = query.where('uid', isEqualTo: uid);
    _requestsSub = _watch(query, _all, alert: () => isAdmin);
  }

  void _listenOwned() {
    _ownedSub?.cancel();
    _owned.clear();
    final venue = ownedVenue;
    if (venue == null) return _rebuild();
    _ownedSub = _watch(
        _db.collection('requests').where('venue', isEqualTo: venue), _owned,
        alert: () => !isAdmin);
  }

  StreamSubscription<Object?> _watch(Query<Map<String, dynamic>> query,
      Map<String, Map<String, dynamic>> target,
      {required bool Function() alert}) {
    var loaded = false;
    return query.snapshots().listen((s) {
      if (loaded) {
        for (final c in s.docChanges) {
          final data = c.doc.data();
          if (c.type == DocumentChangeType.modified &&
              data != null &&
              data['uid'] == uid &&
              data['stage'] == 'arrived' &&
              data['status'] == 'onTheWay' &&
              target[c.doc.id]?['stage'] != 'arrived') {
            news.value = 'الدليفري وصل بطلبك من ${data['venue']}';
          }
          if (c.type == DocumentChangeType.modified &&
              data != null &&
              data['uid'] == uid &&
              target[c.doc.id]?['status'] != data['status']) {
            final status = BookingStatus.values.asNameMap()[data['status']];
            if (status != null) {
              news.value =
                  'طلبك من ${data['venue']} رقم ${data['number']}: ${status.label}';
            }
          }
        }
      }
      target
        ..clear()
        ..addEntries(s.docs.map((d) => MapEntry(d.id, d.data())));
      if (loaded &&
          alert() &&
          s.docChanges.any((c) => c.type == DocumentChangeType.added)) {
        newRequests.value++;
      }
      loaded = true;
      problem = null;
      _rebuild();
    }, onError: _fail);
  }

  void _rebuild() {
    final list = <Request>[];
    for (final d in {..._all, ..._owned, ..._delivery}.entries) {
      try {
        list.add(_read(d.key, d.value));
      } catch (e) {
        debugPrint('طلب تالف ${d.key}: $e');
      }
    }
    list.sort((a, b) => a.created.compareTo(b.created));
    requests
      ..clear()
      ..addAll(list);
    notifyListeners();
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
        location: m['location'] ?? '',
      );
    }
    request.id = id;
    request.uid = m['uid'] ?? '';
    if (request is Order) {
      request.driver = m['driver'] ?? '';
      request.driverName = m['driverName'] ?? '';
      request.hasVoice = m['hasVoice'] == true;
      final type = m['deliveryType'];
      if (type != null) {
        final to = m['recipientInfo'] as Map? ?? const {};
        final a = m['deliveryAddress'] as Map? ?? const {};
        final gift = m['gift'] as Map? ?? const {};
        String text(Map from, String key) => '${from[key] ?? ''}';
        request.recipient = Recipient(
          forOther: type == 'other_person',
          name: text(to, 'name'),
          phone: text(to, 'phone'),
          governorate: text(a, 'governorate'),
          city: text(a, 'city'),
          neighborhood: text(a, 'neighborhood'),
          details: text(a, 'details'),
          building: text(a, 'buildingNumber'),
          floor: text(a, 'floor'),
          courierNote: text(a, 'courierNote'),
          giftMessage: text(gift, 'message'),
          hideSender: gift['hideSender'] == true,
        );
      }
    }
    request.created = m['created'] ?? 0;
    request.adminHidden = m['adminHidden'] == true;
    request.stars = m['stars'] ?? 0;
    request.review = m['review'] ?? '';
    request.reason = m['reason'] ?? '';
    request.noShow = m['noShow'] == true;
    request.stage = m['stage'] ?? '';
    if (request is Order) {
      request.priced = m['courierDue'] != null;
      request.legacy = m['subtotal'] == null || m['freeBy'] != null;
      request.feeState = m['feeState'] ?? '';
      if (request.feeState == 'approved') request.priced = true;
      request.km = (m['km'] as num?)?.toDouble() ?? 0;
      request.minutes = m['minutes'] ?? 0;
      request.zone = m['zone'] ?? 0;
      request.courierDue = m['courierDue'] ?? 0;
      request.appFee = m['appFee'] ?? 0;
    }
    request.status = BookingStatus.values.byName(m['status']);
    return request;
  }

  /// خانات المستلم، منفصلة عن صاحب الطلب.
  Map<String, Object?> _recipientFields(Order o) {
    final r = o.recipient;
    if (r == null) return const {};
    final at = parseLink(o.location);
    return {
      'deliveryType': r.forOther ? 'other_person' : 'my_location',
      'customerInfo': {
        'name': user?.name ?? o.name,
        'phone': user?.phone ?? o.phone,
      },
      'recipientInfo': {'name': r.name, 'phone': r.phone},
      'deliveryAddress': {
        'governorate': r.governorate,
        'city': r.city,
        'neighborhood': r.neighborhood,
        'details': r.details,
        'buildingNumber': r.building,
        'floor': r.floor,
        'courierNote': r.courierNote,
      },
      if (at != null)
        'deliveryLocation': {'latitude': at.$1, 'longitude': at.$2},
      'gift': {'message': r.giftMessage, 'hideSender': r.hideSender},
    };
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
          ..._recipientFields(r),
          if (r.voice.isNotEmpty) 'hasVoice': true,
          'deliveryArea': r.area,
          'address': r.address,
          'fee': r.fee,
          if (parseLink(r.location) != null) ...{
            'lat': parseLink(r.location)!.$1,
            'lng': parseLink(r.location)!.$2,
          },
          'subtotal': r.subtotal,
          'paymentRef': r.paymentRef,
          'location': r.location,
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
      await result.user!.getIdToken(true); // حتى تعرف القواعد إنه صار حساب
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
    await _cancel();
    requests.clear();
    _all.clear();
    _owned.clear();
    ownedVenue = null;
    isDriver = false;
    _delivery.clear();
    isAdmin = false;
    verification = null;
    _badges.clear();
    uid = null;
    user = null;
    await connect();
  }

  /// يحذف الحساب وكل ما يخص صاحبه. يرجع رسالة الخطأ أو null.
  Future<String?> deleteAccount(String password) async {
    try {
      final account = FirebaseAuth.instance.currentUser;
      final mail = account?.email;
      if (account == null || mail == null) return 'سجّل الدخول أولاً';
      await account.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: mail, password: password));
      final db = FirebaseFirestore.instance;
      for (final name in ['requests', 'slots', 'messages']) {
        final found = await db
            .collection(name)
            .where('uid', isEqualTo: account.uid)
            .get();
        for (final d in found.docs) {
          if (d.data()['hasVoice'] == true) {
            try {
              await db.collection('voices').doc(d.id).delete();
            } catch (_) {}
          }
          await d.reference.delete();
        }
      }
      await wipeVerification(account.uid);
      if (isDriver) await db.collection('drivers').doc(account.uid).delete();
      if (ownedVenue != null) {
        await db.collection('owners').doc(account.uid).delete();
      }
      await account.delete();
      final store = await SharedPreferences.getInstance();
      await store.remove('avatar');
      await store.remove('recent');
      avatar.value = null;
      await _restart();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'كلمة المرور غلط';
      }
      return 'ما انحذف الحساب: ${e.code}';
    } catch (_) {
      return 'ما انحذف الحساب، جرّب مرة تانية';
    }
  }

  Future<void> logout() async {
    user = null;
    // الصورة تبع هالحساب، ما بتضل للي بعده
    avatar.value = null;
    try {
      (await SharedPreferences.getInstance()).remove('avatar');
    } catch (_) {}
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await _restart();
  }

  static const maxBookings = 3;

  String? _refusal(Request request) {
    if (request is Order) {
      if (!delivering(request.venue)) return 'المكان موقّف طلبات التوصيل هلق';
      if (!isOpenAt(request.venue, DateTime.now().hour)) {
        return 'المكان مسكّر هلق';
      }
      if (request.subtotal < delivery.minOrder) {
        return 'الحد الأدنى للطلب ${money(delivery.minOrder)}';
      }
    } else if (!manages) {
      final upcoming = myRequests.whereType<Booking>().where((b) =>
          (b.status == BookingStatus.pending ||
              b.status == BookingStatus.confirmed) &&
          b.time.isAfter(DateTime.now()));
      if (upcoming.length >= maxBookings) {
        return 'عندك $maxBookings حجوزات قادمة، ألغِ واحد قبل ما تحجز كمان';
      }
    }
    return null;
  }

  /// يرسل الحجز أو الطلب. يعيد رسالة خطأ أو null عند النجاح.
  Future<String?> add(Request request, {bool basic = false}) async {
    if (uid == null) await connect();
    if (uid == null) return 'ما في اتصال. تأكد من الإنترنت وجرّب مرة تانية';
    final refusal = _refusal(request);
    if (refusal != null) return refusal;
    final doc = _db.collection('requests').doc();
    try {
      // المعاملة تفشل بدون إنترنت ولا تُرسل لاحقاً
      final taken = await _db.runTransaction<bool>((tx) async {
        if (request is Booking) {
          final id = _slotId(request.venue, request.table, request.time);
          final slot = _db.collection('slots').doc(id);
          if ((await tx.get(slot)).exists) return true;
          tx.set(slot,
              {'uid': uid, 'venue': request.venue.name, 'request': doc.id});
          tx.set(doc, {..._write(request), 'slot': id});
        } else {
          final data = _write(request);
          if (basic) {
            for (final key in const [
              'deliveryType',
              'customerInfo',
              'recipientInfo',
              'deliveryAddress',
              'deliveryLocation',
              'gift'
            ]) {
              data.remove(key);
            }
          }
          tx.set(doc, data);
          if (request is Order && request.voice.isNotEmpty) {
            tx.set(_db.collection('voices').doc(doc.id),
                {'data': request.voice});
          }
        }
        return false;
      }).timeout(const Duration(seconds: 20));
      return taken ? 'هالطاولة انحجزت قبل شوي، اختر غيرها' : null;
    } catch (e) {
      final refused = e is FirebaseException && e.code == 'permission-denied';
      if (refused && !basic && request is Order && request.recipient != null) {
        if (request.recipient!.forOther) {
          return 'التوصيل لشخص تاني لسا مو مفعّل. لازم تنتشر قواعد Firestore الجديدة';
        }
        // طلب لصاحب الحساب: منبعته بالشكل القديم
        return add(request, basic: true);
      }
      return 'ما انبعت: $e';
    }
  }

  Future<void> setStatus(Request request, BookingStatus status,
      {String reason = '', bool noShow = false}) async {
    Future<void> send(Map<String, Object> data) {
      final batch = _db.batch()
        ..update(_db.collection('requests').doc(request.id), data);
      if (request is Booking &&
          (status == BookingStatus.rejected ||
              status == BookingStatus.cancelled)) {
        batch.delete(_db
            .collection('slots')
            .doc(_slotId(request.venue, request.table, request.time)));
      }
      return batch.commit();
    }

    final basic = <String, Object>{'status': status.name};
    final extra = <String, Object>{
      if (reason.isNotEmpty) 'reason': reason,
      if (noShow) 'noShow': true,
    };
    try {
      try {
        await send({...basic, ...extra});
      } on FirebaseException catch (e) {
        // القواعد القديمة ما بتسمح بالحقول الجديدة
        if (extra.isEmpty || e.code != 'permission-denied') rethrow;
        await send(basic);
      }
    } catch (e) {
      _fail(e);
    }
  }
}
