import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/analytics_ux/services/review_service.dart';
import 'package:itcs444_coffee_app/comparison_search/models/rating_info.dart';
import 'package:itcs444_coffee_app/comparison_search/services/comparison_service.dart';

/// Final Project – Dynamic Rating Sync.
///
/// 1. Listens to each branch's reviews live (Student 5's ReviewService).
/// 2. Writes the up-to-date averages back to branches/{id}.ratingSummary,
///    the field Student 1's ProfileService leaves for the reviews feature.
///    That way every screen (cards, comparison, sorting) uses the same numbers.
class RatingSyncService {
  final _reviews = ReviewService();
  final _db = FirebaseFirestore.instance;

  /// Live rating for one branch; updates whenever a review is added,
  /// edited or deleted.
  Stream<RatingInfo> watch(String branchId) =>
      _reviews.watchSummary(branchId).map(RatingInfo.fromSummary);

  /// Saves the rating on the branch document (only the ratingSummary field).
  Future<void> writeSummary(String branchId, RatingInfo info) {
    return _db
        .collection(ComparisonService.branchesCollection)
        .doc(branchId)
        .update({
      'ratingSummary': {
        ...info.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    });
  }
}
