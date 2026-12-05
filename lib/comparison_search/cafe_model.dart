import '../auth_profiles/models/branch.dart';

// ---------------------------------------------------------------------------
// Step 1: The Cafe class
// ---------------------------------------------------------------------------
class Cafe {
  // ---- Basic info ----
  final String id;
  final String name; // e.g. 'Palm & Pour'
  final String area; // e.g. 'Seef', 'Adliya', 'Saar', 'Zallaq'
  final String imageUrl; // network URL, 'assets/...' path, or '' for placeholder
  final String openingHours; // e.g. '7 am – 12 am'
  final int seatingCapacity;

  // ---- Drink prices (BHD) ----
  final double spanishLattePrice;
  final double espressoPrice;
  final double v60Price;

  // ---- Work & study metrics ----
  final String wifiSpeedTier; // 'Basic', 'Fast', 'Very Fast'
  final int wifiSpeedMbps; // e.g. 85
  final int wifiRating; // 1..5
  final bool hasPowerOutlets;
  final String outletLevel; // 'None', 'Some', 'Plenty'
  final String noiseLevel; // 'Quiet', 'Moderate', 'Lively'
  final int seatingComfort; // 1..5

  // ---- Convenience & tags ----
  final bool hasParking;
  final bool hasOutdoorSeating;
  final bool isOpenLate;
  final List<String> categoryTags; // 'Best for Study', 'Specialty V60', 'Open Late'

  // ---- Ratings & state ----
  final double coffeeQualityRating; // 0..5
  final double wifiReliabilityRating; // 0..5
  final double studyVibeRating; // 0..5
  final double valueForMoneyRating; // 0..5
  final int reviewCount;
  final bool isSaved;

  const Cafe({
    required this.id,
    required this.name,
    required this.area,
    this.imageUrl = '',
    this.openingHours = '',
    this.seatingCapacity = 0,
    this.spanishLattePrice = 0,
    this.espressoPrice = 0,
    this.v60Price = 0,
    this.wifiSpeedTier = 'Basic',
    this.wifiSpeedMbps = 0,
    this.wifiRating = 3,
    this.hasPowerOutlets = false,
    this.outletLevel = 'None',
    this.noiseLevel = 'Moderate',
    this.seatingComfort = 3,
    this.hasParking = false,
    this.hasOutdoorSeating = false,
    this.isOpenLate = false,
    this.categoryTags = const [],
    this.coffeeQualityRating = 0,
    this.wifiReliabilityRating = 0,
    this.studyVibeRating = 0,
    this.valueForMoneyRating = 0,
    this.reviewCount = 0,
    this.isSaved = false,
  });

  // -------------------------------------------------------------------------
  // Step 2: Helper getters (calculated values, no extra storage needed)
  // -------------------------------------------------------------------------

  /// Average of the three tracked drinks, in BHD.
  double get averageDrinkPriceBhd {
    return (spanishLattePrice + espressoPrice + v60Price) / 3;
  }

  /// Cheapest of the three drinks – used for "Drinks from X BHD" on the card.
  double get lowestDrinkPrice {
    double lowest = espressoPrice;
    if (spanishLattePrice < lowest) {
      lowest = spanishLattePrice;
    }
    if (v60Price < lowest) {
      lowest = v60Price;
    }
    return lowest;
  }

  /// Overall star rating = average of the four attribute ratings.
  double get overallRating {
    double total = coffeeQualityRating +
        wifiReliabilityRating +
        studyVibeRating +
        valueForMoneyRating;
    return total / 4;
  }

  /// True when the cafe is a good place to study.
  bool get isStudyFriendly {
    if (categoryTags.contains('Best for Study')) {
      return true;
    }
    if (noiseLevel == 'Quiet' && hasPowerOutlets && wifiRating >= 4) {
      return true;
    }
    return false;
  }

  /// Text shown in the card's info strip, e.g. '85 Mbps'.
  String get wifiLabel {
    if (wifiSpeedMbps > 0) {
      return '$wifiSpeedMbps Mbps';
    }
    return wifiSpeedTier;
  }

  /// Text for outlets, e.g. 'Plenty of plugs'.
  String get outletLabel {
    if (outletLevel == 'Plenty') {
      return 'Plenty of plugs';
    } else if (outletLevel == 'Some') {
      return 'Some plugs';
    }
    return 'No plugs';
  }

  /// Text for seating comfort, used in the comparison matrix.
  String get seatingComfortLabel {
    if (seatingComfort >= 4) {
      return 'Cushioned';
    } else if (seatingComfort == 3) {
      return 'Standard';
    }
    return 'Basic';
  }

  /// Formats any price as '1.800 BHD' (BHD uses 3 decimal places).
  static String formatBhd(double price) {
    return '${price.toStringAsFixed(3)} BHD';
  }

  // -------------------------------------------------------------------------
  // Step 3: copyWith – make a changed copy (e.g. toggle isSaved)
  // -------------------------------------------------------------------------
  Cafe copyWith({bool? isSaved}) {
    return Cafe(
      id: id,
      name: name,
      area: area,
      imageUrl: imageUrl,
      openingHours: openingHours,
      seatingCapacity: seatingCapacity,
      spanishLattePrice: spanishLattePrice,
      espressoPrice: espressoPrice,
      v60Price: v60Price,
      wifiSpeedTier: wifiSpeedTier,
      wifiSpeedMbps: wifiSpeedMbps,
      wifiRating: wifiRating,
      hasPowerOutlets: hasPowerOutlets,
      outletLevel: outletLevel,
      noiseLevel: noiseLevel,
      seatingComfort: seatingComfort,
      hasParking: hasParking,
      hasOutdoorSeating: hasOutdoorSeating,
      isOpenLate: isOpenLate,
      categoryTags: categoryTags,
      coffeeQualityRating: coffeeQualityRating,
      wifiReliabilityRating: wifiReliabilityRating,
      studyVibeRating: studyVibeRating,
      valueForMoneyRating: valueForMoneyRating,
      reviewCount: reviewCount,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  // -------------------------------------------------------------------------
  // Step 4: Build a Cafe from Student 1's Branch model (Firestore data).
  // Lets the comparison screen use real branches later instead of mock data.
  // -------------------------------------------------------------------------
  factory Cafe.fromBranch(Branch b) {
    // Wi-Fi: 'basic' / 'fast' / 'very_fast'
    String tier = 'Basic';
    int wifiRating = 2;
    if (b.wifiTier == 'fast') {
      tier = 'Fast';
      wifiRating = 4;
    } else if (b.wifiTier == 'very_fast') {
      tier = 'Very Fast';
      wifiRating = 5;
    }

    // Outlets: 'none' / 'few' / 'many'
    String outletLevel = 'None';
    if (b.outlets == 'few') {
      outletLevel = 'Some';
    } else if (b.outlets == 'many') {
      outletLevel = 'Plenty';
    }

    // Noise: 'quiet' / 'moderate' / 'lively'  ->  'Quiet' / ...
    String noise = 'Moderate';
    if (b.noiseLevel == 'quiet') {
      noise = 'Quiet';
    } else if (b.noiseLevel == 'lively') {
      noise = 'Lively';
    }

    // Display name: 'Palm & Pour' or 'Palm & Pour – Seef'
    String displayName = b.cafeName;
    if (b.branchName.isNotEmpty) {
      displayName = '${b.cafeName} – ${b.branchName}';
    }

    String image = '';
    if (b.photoUrls.isNotEmpty) {
      image = b.photoUrls[0];
    }

    // Ratings may be missing until the Final Project adds reviews.
    final r = b.ratingSummary;

    return Cafe(
      id: b.id,
      name: displayName,
      area: b.area,
      imageUrl: image,
      seatingCapacity: b.seatingCapacity,
      spanishLattePrice: b.spanishLattePrice,
      espressoPrice: b.espressoPrice,
      v60Price: b.v60Price,
      wifiSpeedTier: tier,
      wifiRating: wifiRating,
      hasPowerOutlets: outletLevel != 'None',
      outletLevel: outletLevel,
      noiseLevel: noise,
      seatingComfort: b.seatingComfort,
      hasParking: b.parking,
      hasOutdoorSeating: b.outdoorSeating,
      isOpenLate: b.openLate,
      categoryTags: b.categoryTags,
      coffeeQualityRating: (r['coffeeQuality'] ?? 0).toDouble(),
      wifiReliabilityRating: (r['wifiReliability'] ?? 0).toDouble(),
      studyVibeRating: (r['studyVibe'] ?? 0).toDouble(),
      valueForMoneyRating: (r['valueForMoney'] ?? 0).toDouble(),
      reviewCount: (r['count'] ?? 0).toInt(),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 5: SavedComparisonList – a named group of 2–3 cafes
// e.g. 'Exam Study Spots' -> ['c1', 'c2']
// ---------------------------------------------------------------------------
class SavedComparisonList {
  final String id;
  final String name;
  final List<String> cafeIds;
  final DateTime createdAt;

  SavedComparisonList({
    required this.id,
    required this.name,
    required this.cafeIds,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Finds the full Cafe objects for this list from a bigger list of cafes.
  List<Cafe> cafesFrom(List<Cafe> allCafes) {
    List<Cafe> result = [];
    for (Cafe cafe in allCafes) {
      if (cafeIds.contains(cafe.id)) {
        result.add(cafe);
      }
    }
    return result;
  }
}