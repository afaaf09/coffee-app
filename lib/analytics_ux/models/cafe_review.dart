import 'package:cloud_firestore/cloud_firestore.dart';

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
  });

  double get overallRating =>
      (coffeeQuality +
          wifiReliability +
          studyVibe +
          valueForMoney) /
      4;

  factory CafeReview.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return CafeReview(
      customerId: id,
      customerName: data['customerName'] ?? '',
      coffeeQuality: (data['coffeeQuality'] ?? 0).toInt(),
      wifiReliability: (data['wifiReliability'] ?? 0).toInt(),
      studyVibe: (data['studyVibe'] ?? 0).toInt(),
      valueForMoney: (data['valueForMoney'] ?? 0).toInt(),
      comment: data['comment'] ?? '',
      photo: data['photo'] ?? '',
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ??
              DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerName': customerName,
      'coffeeQuality': coffeeQuality,
      'wifiReliability': wifiReliability,
      'studyVibe': studyVibe,
      'valueForMoney': valueForMoney,
      'comment': comment,
      'photo': photo,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}