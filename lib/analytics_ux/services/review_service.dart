import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cafe_review.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _reviews(
    String branchId,
  ) {
    return _db
        .collection('branches')
        .doc(branchId)
        .collection('reviews');
  }

  // Retrieve all reviews for one café branch.
  Stream<List<CafeReview>> watchReviews(String branchId) {
    return _reviews(branchId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => CafeReview.fromMap(
                  doc.id,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  // Create or update a customer's review.
  Future<void> saveReview(
    String branchId,
    CafeReview review,
  ) async {
    await _reviews(branchId)
        .doc(review.customerId)
        .set(review.toMap());
  }

  // Delete a customer's review.
  Future<void> deleteReview(
    String branchId,
    String customerId,
  ) async {
    await _reviews(branchId)
        .doc(customerId)
        .delete();
  }

  // Calculate the average of each rating attribute.
  static Map<String, dynamic> calculateSummary(
    List<CafeReview> reviews,
  ) {
    if (reviews.isEmpty) {
      return {
        'coffeeQuality': 0.0,
        'wifiReliability': 0.0,
        'studyVibe': 0.0,
        'valueForMoney': 0.0,
        'count': 0,
      };
    }

    double coffee = 0;
    double wifi = 0;
    double study = 0;
    double value = 0;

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

  // Provide live rating averages to other screens.
  Stream<Map<String, dynamic>> watchSummary(
    String branchId,
  ) {
    return watchReviews(branchId).map(calculateSummary);
  }

  Future<double?> getOwnerAverageRating(
  List<String> branchIds,
) async {
  double total = 0;
  int count = 0;

  for (final branchId in branchIds) {
    final snapshot = await _reviews(branchId).get();

    for (final doc in snapshot.docs) {
      final review = CafeReview.fromMap(
        doc.id,
        doc.data(),
      );

      total += review.overallRating;
      count++;
    }
  }

  return count == 0 ? null : total / count;
}
}