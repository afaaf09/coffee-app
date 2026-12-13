class Branch {
  final String id;
  final String cafeId;
  final String ownerId;
  final String cafeName;
  final String branchName;
  final String area;
  final int seatingCapacity;
  final Map<String, dynamic> openingHours; // {mon: {open, close, closed}, ...}
  final String wifiTier; // basic, fast, very_fast
  final String outlets; // none, few, many
  final String noiseLevel; // quiet, moderate, lively
  final int seatingComfort; // 1..5
  final bool parking;
  final bool outdoorSeating;
  final bool studyFriendly;
  final bool openLate;
  final bool isActive; // only active branches are shown to customers
  final List<String> categoryTags;
  final double espressoPrice; // BHD
  final double spanishLattePrice;
  final double v60Price;
  final List<String> photoUrls;
  final List<String> menuPhotoUrls;
  final Map<String, dynamic> ratingSummary;

  Branch({
    required this.id,
    required this.ownerId,
    this.cafeId = '',
    this.cafeName = '',
    this.branchName = '',
    this.area = '',
    this.seatingCapacity = 0,
    this.openingHours = const {},
    this.wifiTier = 'basic',
    this.outlets = 'none',
    this.noiseLevel = 'moderate',
    this.seatingComfort = 3,
    this.parking = false,
    this.outdoorSeating = false,
    this.studyFriendly = false,
    this.openLate = false,
    this.isActive = true,
    this.categoryTags = const [],
    this.espressoPrice = 0,
    this.spanishLattePrice = 0,
    this.v60Price = 0,
    this.photoUrls = const [],
    this.menuPhotoUrls = const [],
    this.ratingSummary = const {},
  });

  // Average of the prices that are set, so a missing price (0) does not pull it down.
  double get avgDrinkPrice {
    final set = [espressoPrice, spanishLattePrice, v60Price].where((p) => p > 0);
    if (set.isEmpty) return 0;
    return set.reduce((a, b) => a + b) / set.length;
  }

  // How complete the branch profile is, from 0 to 100. Owners see this on their profile.
  int get completion {
    final checks = [
      cafeName.isNotEmpty,
      area.isNotEmpty,
      seatingCapacity > 0,
      openingHours.isNotEmpty,
      espressoPrice > 0 && spanishLattePrice > 0 && v60Price > 0,
      photoUrls.isNotEmpty,
      menuPhotoUrls.isNotEmpty,
    ];
    return (checks.where((c) => c).length * 100 / checks.length).round();
  }

  factory Branch.fromMap(String id, Map<String, dynamic> m) {
    final prices = Map<String, dynamic>.from(m['prices'] ?? {});
    return Branch(
      id: id,
      cafeId: m['cafeId'] ?? '',
      ownerId: m['ownerId'] ?? '',
      cafeName: m['cafeName'] ?? '',
      branchName: m['branchName'] ?? '',
      area: m['area'] ?? '',
      seatingCapacity: (m['seatingCapacity'] ?? 0).toInt(),
      openingHours: Map<String, dynamic>.from(m['openingHours'] ?? {}),
      wifiTier: m['wifiTier'] ?? 'basic',
      outlets: m['outlets'] ?? 'none',
      noiseLevel: m['noiseLevel'] ?? 'moderate',
      seatingComfort: (m['seatingComfort'] ?? 3).toInt(),
      parking: m['parking'] ?? false,
      outdoorSeating: m['outdoorSeating'] ?? false,
      studyFriendly: m['studyFriendly'] ?? false,
      openLate: m['openLate'] ?? false,
      isActive: m['isActive'] ?? true,
      categoryTags: List<String>.from(m['categoryTags'] ?? []),
      espressoPrice: (prices['espresso'] ?? 0).toDouble(),
      spanishLattePrice: (prices['spanishLatte'] ?? 0).toDouble(),
      v60Price: (prices['v60'] ?? 0).toDouble(),
      photoUrls: List<String>.from(m['photoUrls'] ?? []),
      menuPhotoUrls: List<String>.from(m['menuPhotoUrls'] ?? []),
      ratingSummary: Map<String, dynamic>.from(m['ratingSummary'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() => {
        'cafeId': cafeId,
        'ownerId': ownerId,
        'cafeName': cafeName,
        'branchName': branchName,
        'area': area,
        'seatingCapacity': seatingCapacity,
        'openingHours': openingHours,
        'wifiTier': wifiTier,
        'outlets': outlets,
        'noiseLevel': noiseLevel,
        'seatingComfort': seatingComfort,
        'parking': parking,
        'outdoorSeating': outdoorSeating,
        'studyFriendly': studyFriendly,
        'openLate': openLate,
        'isActive': isActive,
        'categoryTags': categoryTags,
        'prices': {
          'espresso': espressoPrice,
          'spanishLatte': spanishLattePrice,
          'v60': v60Price,
        },
        'avgDrinkPrice': avgDrinkPrice,
        'photoUrls': photoUrls,
        'menuPhotoUrls': menuPhotoUrls,
        'ratingSummary': ratingSummary,
      };
}
