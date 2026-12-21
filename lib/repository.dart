import 'package:flutter/foundation.dart';

import 'models.dart';

/// بيانات تجريبية في الذاكرة، تضيع عند إغلاق التطبيق.
class Repository extends ChangeNotifier {
  static const areas = ['المنطقة ١', 'المنطقة ٢'];

  static const menus = {
    'مطعم': ['مقبلات مشكلة', 'فتوش', 'مشاوي مشكلة', 'حلو اليوم'],
    'كافيه': ['قهوة عربية', 'كابتشينو', 'عصير طبيعي', 'قطعة كيك'],
  };

  final List<Venue> venues = [
    Venue(name: 'مطعم الدار', type: 'مطعم', area: areas[0]),
    Venue(name: 'كافيه الزاوية', type: 'كافيه', area: areas[1]),
    Venue(name: 'مشاوي الحارة', type: 'مطعم', area: areas[1]),
    Venue(name: 'قهوة المسا', type: 'كافيه', area: areas[0]),
  ];

  final List<Booking> bookings = [];
  User? user;

  void login(User value) {
    user = value;
    notifyListeners();
  }

  void logout() {
    user = null;
    bookings.clear();
    notifyListeners();
  }

  Booking book(Venue venue, String name, String phone, DateTime time, int guests) {
    final booking = Booking(
      number: 1001 + bookings.length,
      venue: venue,
      name: name,
      phone: phone,
      time: time,
      guests: guests,
    );
    bookings.add(booking);
    notifyListeners();
    return booking;
  }

  void setStatus(Booking booking, BookingStatus status) {
    booking.status = status;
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
