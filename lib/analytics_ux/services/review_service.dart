import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/cafe_review.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _reviews(String branchId) =>
      _db.collection('branches').doc(branchId).collection('reviews');

  Stream<List<CafeReview>> watchReviews(String branchId) => _reviews(branchId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => CafeReview.fromMap(doc.id, doc.data()))
          .toList());

  /// Saves a customer's rating without erasing an existing owner's reply.
  /// Gets the customer's actual profile name from Firestore, not a typed name.
  Future<void> saveReview(String branchId, CafeReview review) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != review.customerId) {
      throw StateError('Sign in as the reviewing customer first.');
    }
    if ([review.coffeeQuality, review.wifiReliability, review.studyVibe,
          review.valueForMoney].any((rating) => rating < 1 || rating > 5)) {
      throw ArgumentError('All category ratings must be from 1 to 5.');
    }
    if (review.comment.length > 500 || review.photo.length > 500000) {
      throw ArgumentError('The review is too long.');
    }

    final profile = await _db.collection('users').doc(uid).get();
    if (!profile.exists || profile.data()?['role'] != 'customer') {
      throw StateError('Only customer accounts can submit reviews.');
    }
    final storedName = (profile.data()?['name'] ?? '').toString();
    final data = review.toMap();
    data['customerName'] = storedName.trim().isNotEmpty ? storedName : 'Customer';
    data['updatedAt'] = FieldValue.serverTimestamp();

    final reference = _reviews(branchId).doc(uid);
    final old = await reference.get();
    if (!old.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await reference.set(data, SetOptions(merge: true));
  }

  Future<void> deleteReview(String branchId, String customerId) async {
    if (FirebaseAuth.instance.currentUser?.uid != customerId) {
      throw StateError('You may delete only your own review.');
    }
    await _reviews(branchId).doc(customerId).delete();
  }

  /// The branch owner can reply but cannot change a customer's scores/comment.
  Future<void> replyToReview(
    String branchId,
    String customerId,
    String reply,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in as the owner first.');
    final branch = await _db.collection('branches').doc(branchId).get();
    if (!branch.exists || branch.data()?['ownerId'] != uid) {
      throw StateError('You can reply only to your own café reviews.');
    }
    final message = reply.trim();
    if (message.length > 600) {
      throw ArgumentError('Reply cannot exceed 600 characters.');
    }
    final updates = <String, dynamic>{
      'ownerReply': message.isEmpty ? FieldValue.delete() : message,
      'ownerRepliedAt': message.isEmpty
          ? FieldValue.delete()
          : FieldValue.serverTimestamp(),
    };
    await _reviews(branchId).doc(customerId).update(updates);
  }

  static Map<String, dynamic> calculateSummary(List<CafeReview> reviews) {
    if (reviews.isEmpty) {
      return {
        'coffeeQuality': 0.0, 'wifiReliability': 0.0,
        'studyVibe': 0.0, 'valueForMoney': 0.0, 'count': 0,
      };
    }
    double coffee = 0, wifi = 0, study = 0, value = 0;
    for (final review in reviews) {
      coffee += review.coffeeQuality;
      wifi += review.wifiReliability;
      study += review.studyVibe;
      value += review.valueForMoney;
    }
    return {
      'coffeeQuality': coffee / reviews.length,
      'wifiReliability': wifi / reviews.length,
      'studyVibe': study / reviews.length,
      'valueForMoney': value / reviews.length,
      'count': reviews.length,
    };
  }

  Stream<Map<String, dynamic>> watchSummary(String branchId) =>
      watchReviews(branchId).map(calculateSummary);

  Future<double?> getOwnerAverageRating(List<String> branchIds) async {
    double total = 0;
    int count = 0;
    for (final branchId in branchIds) {
      final snapshot = await _reviews(branchId).get();
      for (final doc in snapshot.docs) {
        final review = CafeReview.fromMap(doc.id, doc.data());
        total += review.overallRating;
        count++;
      }
    }
    return count == 0 ? null : total / count;
  }
}
