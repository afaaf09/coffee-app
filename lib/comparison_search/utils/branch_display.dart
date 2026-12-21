import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/profile_options.dart';

/// Display helpers for [Branch] used by the comparison & search module.
///
/// This is an extension, so Student 1's Branch model is NOT modified.
/// Labels come from Student 1's ProfileOptions so every screen matches.
extension BranchDisplay on Branch {
  /// "Cafe Name – Branch" (or just the cafe name if there is no branch name).
  String get displayName {
    if (branchName.trim().isEmpty) return cafeName;
    if (cafeName.trim().isEmpty) return branchName;
    return '$cafeName – $branchName';
  }

  String get coverPhoto => photoUrls.isNotEmpty ? photoUrls.first : '';

  /// Kept for older code: same as Branch.avgDrinkPrice (ignores unset prices).
  double get averagePrice => avgDrinkPrice;

  // ---------------- Wi-Fi ----------------
  String get wifiLabel => ProfileOptions.label(ProfileOptions.wifiTiers, wifiTier);
  int get wifiRank => const {'basic': 1, 'fast': 2, 'very_fast': 3}[wifiTier] ?? 0;

  // ---------------- Outlets ----------------
  String get outletsLabel => ProfileOptions.label(ProfileOptions.outlets, outlets);
  int get outletsRank => const {'none': 0, 'few': 1, 'many': 2}[outlets] ?? 0;

  // ---------------- Noise ----------------
  String get noiseLabel =>
      ProfileOptions.label(ProfileOptions.noiseLevels, noiseLevel);

  /// Lower = quieter.
  int get noiseRank =>
      const {'quiet': 0, 'moderate': 1, 'lively': 2}[noiseLevel] ?? 1;

  // ---------------- Comfort ----------------
  String get comfortLabel => '$seatingComfort / 5';

  // ---------------- Opening hours ----------------
  /// Today's hours from openingHours = {mon: {open, close, closed}, ...}.
  String get todayHours {
    const keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final day = openingHours[keys[DateTime.now().weekday - 1]];
    if (day is! Map) return '—';
    if (day['closed'] == true) return 'Closed today';
    final open = day['open'];
    final close = day['close'];
    if (open == null || close == null) return '—';
    return '$open – $close';
  }
}

/// 2.2 -> "2.200", 0 -> "N/A"
String formatBhd(double value) => value > 0 ? value.toStringAsFixed(3) : 'N/A';
