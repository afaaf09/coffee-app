import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';

/// Live rating numbers for one branch (Final Project: Dynamic Rating Sync).
///
/// Built from the reviews summary of Student 5's ReviewService
/// (branches/{id}/reviews), or from the `ratingSummary` saved on the branch.
class RatingInfo {
  final double average; // overall, 0..5
  final int count; // number of reviews
  final double coffeeQuality;
  final double wifiReliability;
  final double studyVibe;
  final double valueForMoney;

  const RatingInfo({
    this.average = 0,
    this.count = 0,
    this.coffeeQuality = 0,
    this.wifiReliability = 0,
    this.studyVibe = 0,
    this.valueForMoney = 0,
  });

  static const empty = RatingInfo();

  bool get hasRatings => average > 0;

  /// "4.3" or "New" when the café has no reviews yet.
  String get label => hasRatings ? average.toStringAsFixed(1) : 'New';

  static double _num(Object? v) => v is num ? v.toDouble() : 0;

  /// From ReviewService.calculateSummary / watchSummary.
  factory RatingInfo.fromSummary(Map<String, dynamic> s) {
    final count = s['count'] is num ? (s['count'] as num).toInt() : 0;
    final coffee = _num(s['coffeeQuality']);
    final wifi = _num(s['wifiReliability']);
    final study = _num(s['studyVibe']);
    final value = _num(s['valueForMoney']);
    final stored = _num(s['average']);
    return RatingInfo(
      count: count,
      coffeeQuality: coffee,
      wifiReliability: wifi,
      studyVibe: study,
      valueForMoney: value,
      average: stored > 0
          ? stored
          : (count == 0 ? 0 : (coffee + wifi + study + value) / 4),
    );
  }

  /// From the `ratingSummary` map stored on the branch document.
  factory RatingInfo.fromBranch(Branch b) =>
      b.ratingSummary.isEmpty ? empty : RatingInfo.fromSummary(b.ratingSummary);

  /// What is written to branches/{id}.ratingSummary.
  Map<String, dynamic> toMap() => {
        'average': average,
        'count': count,
        'coffeeQuality': coffeeQuality,
        'wifiReliability': wifiReliability,
        'studyVibe': studyVibe,
        'valueForMoney': valueForMoney,
      };

  @override
  bool operator ==(Object other) =>
      other is RatingInfo &&
      other.average == average &&
      other.count == count &&
      other.coffeeQuality == coffeeQuality &&
      other.wifiReliability == wifiReliability &&
      other.studyVibe == studyVibe &&
      other.valueForMoney == valueForMoney;

  @override
  int get hashCode => Object.hash(
      average, count, coffeeQuality, wifiReliability, studyVibe, valueForMoney);
}
