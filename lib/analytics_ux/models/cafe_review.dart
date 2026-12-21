import 'package:cloud_firestore/cloud_firestore.dart';

/// One review per customer per branch: branches/{branchId}/reviews/{customerId}.
class CafeReview {
  final String customerId;
  final String customerName;
  final int coffeeQuality;
  final int wifiReliability;
  final int studyVibe;
  final int valueForMoney;
  final String comment;
  final String photo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String ownerReply;
  final DateTime? ownerRepliedAt;

  const CafeReview({
    required this.customerId,
    required this.customerName,
    required this.coffeeQuality,
    required this.wifiReliability,
    required this.studyVibe,
    required this.valueForMoney,
    required this.comment,
    required this.photo,
    required this.createdAt,
    this.updatedAt,
    this.ownerReply = '',
    this.ownerRepliedAt,
  });

  double get overallRating =>
      (coffeeQuality + wifiReliability + studyVibe + valueForMoney) / 4;

  factory CafeReview.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parseDate(Object? value) =>
        value is Timestamp ? value.toDate() : null;
    int score(Object? value) => value is num ? value.toInt() : 0;
    return CafeReview(
      customerId: id,
      customerName: (data['customerName'] ?? '').toString(),
      coffeeQuality: score(data['coffeeQuality']),
      wifiReliability: score(data['wifiReliability']),
      studyVibe: score(data['studyVibe']),
      valueForMoney: score(data['valueForMoney']),
      comment: (data['comment'] ?? '').toString(),
      photo: (data['photo'] ?? '').toString(),
      createdAt: parseDate(data['createdAt']) ?? DateTime.now(),
      updatedAt: parseDate(data['updatedAt']),
      ownerReply: (data['ownerReply'] ?? '').toString(),
      ownerRepliedAt: parseDate(data['ownerRepliedAt']),
    );
  }

  /// Customer-editable data only. Owner replies are never overwritten here.
  Map<String, dynamic> toMap() => {
        'customerName': customerName,
        'coffeeQuality': coffeeQuality,
        'wifiReliability': wifiReliability,
        'studyVibe': studyVibe,
        'valueForMoney': valueForMoney,
        'comment': comment,
        'photo': photo,
      };
}
