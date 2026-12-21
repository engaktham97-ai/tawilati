class Venue {
  final String name;
  final String type; // مطعم أو كافيه
  final String area;
  final String phone;
  bool active;

  Venue({
    required this.name,
    required this.type,
    required this.area,
    this.phone = '',
    this.active = true,
  });
}

enum BookingStatus { pending, confirmed, rejected }

extension BookingStatusLabel on BookingStatus {
  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'بانتظار تأكيد المطعم';
      case BookingStatus.confirmed:
        return 'مؤكد';
      case BookingStatus.rejected:
        return 'مرفوض';
    }
  }
}

class Booking {
  final int number;
  final Venue venue;
  final String name;
  final String phone;
  final DateTime time;
  final int guests;
  BookingStatus status = BookingStatus.pending;

  Booking({
    required this.number,
    required this.venue,
    required this.name,
    required this.phone,
    required this.time,
    required this.guests,
  });
}

class User {
  final String name;
  final String phone;
  const User(this.name, this.phone);
}

String formatDate(DateTime t) => '${t.year}/${t.month}/${t.day}';
