import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/booking_calendar/models/booking_model.dart';

/// Firestore access for table bookings.
///
/// Queries use a single equality filter and are sorted in the app,
/// so no composite Firestore indexes are needed.
class BookingService {
  static const collection = 'bookings';

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection(collection);

  /// Saves a new booking and returns it with its Firestore id.
  Future<Booking> create(Booking booking) async {
    final ref = await _bookings.add({
      ...booking.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return Booking.fromMap(ref.id, booking.toMap());
  }

  /// Bookings made by one customer.
  Stream<List<Booking>> customerBookings(String customerId) =>
      _watch(_bookings.where('customerId', isEqualTo: customerId));

  /// Bookings at any branch owned by this owner.
  Stream<List<Booking>> ownerBookings(String ownerId) =>
      _watch(_bookings.where('ownerId', isEqualTo: ownerId));

  Future<void> setStatus(
    String bookingId,
    String status, {
    String cancelledBy = '',
  }) {
    return _bookings.doc(bookingId).update({
      'status': status,
      'cancelledBy': cancelledBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Booking>> _watch(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snap) =>
        snap.docs.map((d) => Booking.fromMap(d.id, d.data())).toList()
          ..sort(Booking.byStart));
  }
}
