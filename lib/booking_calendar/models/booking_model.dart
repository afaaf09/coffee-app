/// A table reservation stored in the Firestore `bookings` collection.
///
/// Customers create bookings; the owner of the booked branch can see them
/// and change their status (completed, no-show, cancelled).
class Booking {
  static const confirmed = 'confirmed';
  static const completed = 'completed';
  static const noShow = 'no_show';
  static const cancelled = 'cancelled';

  final String id;
  final String branchId;
  final String ownerId;
  final String customerId;
  final String cafe;
  final DateTime day; // date only (time is in [time])
  final String time; // e.g. "06:00 PM"
  final int guests;
  final String name;
  final String phone;
  final String request;
  final String status;
  final String cancelledBy; // 'customer' or 'owner' when cancelled

  Booking({
    this.id = '',
    this.branchId = '',
    this.ownerId = '',
    this.customerId = '',
    required this.cafe,
    required DateTime day,
    required this.time,
    required this.guests,
    required this.name,
    required this.phone,
    required this.request,
    this.status = confirmed,
    this.cancelledBy = '',
  }) : day = DateTime(day.year, day.month, day.day);

  /// Display date, e.g. 17/12/2026.
  String get date => '${day.day}/${day.month}/${day.year}';

  /// Sortable storage key, e.g. 2026-12-17.
  String get dateKey =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  /// Minutes since midnight for a "hh:mm AM/PM" time.
  int get minutes => timeToMinutes(time);

  DateTime get startsAt => day.add(Duration(minutes: minutes));

  bool get isConfirmed => status == confirmed;
  bool get isCancelled => status == cancelled;
  bool get isUpcoming => isConfirmed && startsAt.isAfter(DateTime.now());

  bool isOn(DateTime d) =>
      day.year == d.year && day.month == d.month && day.day == d.day;

  String get statusLabel {
    switch (status) {
      case completed:
        return 'Completed';
      case noShow:
        return 'No-show';
      case cancelled:
        return cancelledBy == 'owner' ? 'Cancelled by cafe' : 'Cancelled';
      default:
        return 'Confirmed';
    }
  }

  factory Booking.fromMap(String id, Map<String, dynamic> m) {
    final parts = (m['date'] ?? '').toString().split('-');
    final day = parts.length == 3
        ? DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]))
        : DateTime.now();
    return Booking(
      id: id,
      branchId: m['branchId'] ?? '',
      ownerId: m['ownerId'] ?? '',
      customerId: m['customerId'] ?? '',
      cafe: m['cafeName'] ?? '',
      day: day,
      time: m['time'] ?? '',
      guests: (m['guests'] ?? 1).toInt(),
      name: m['name'] ?? '',
      phone: m['phone'] ?? '',
      request: m['request'] ?? '',
      status: m['status'] ?? confirmed,
      cancelledBy: m['cancelledBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'branchId': branchId,
        'ownerId': ownerId,
        'customerId': customerId,
        'cafeName': cafe,
        'date': dateKey,
        'time': time,
        'guests': guests,
        'name': name,
        'phone': phone,
        'request': request,
        'status': status,
        'cancelledBy': cancelledBy,
      };

  /// Sorts bookings by date, then time.
  static int byStart(Booking a, Booking b) => a.startsAt.compareTo(b.startsAt);
}

/// "06:30 PM" -> 1110. Unknown formats sort last of the day.
int timeToMinutes(String time) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
      .firstMatch(time.trim());
  if (match == null) return 24 * 60 - 1;
  var hour = int.parse(match.group(1)!) % 12;
  if (match.group(3)!.toUpperCase() == 'PM') hour += 12;
  return hour * 60 + int.parse(match.group(2)!);
}
