import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/services/comparison_service.dart';

/// Mock cafe branches for testing the cafe cards, search and comparison.
/// Uses Student 1's Branch model, so the data shape matches the real app.

String _photo(String id) => 'https://images.unsplash.com/photo-$id?w=600&q=80';

Map<String, dynamic> _hours(String open, String close) => {
      for (final d in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])
        d: {'open': open, 'close': close, 'closed': false},
    };

final List<Branch> sampleBranches = [
  Branch(
    id: 'sample_cloud_nine',
    ownerId: 'demo_owner',
    cafeName: 'Cloud Nine Roasters',
    branchName: 'Adliya',
    area: 'Adliya',
    seatingCapacity: 48,
    openingHours: _hours('07:00', '23:30'),
    wifiTier: 'very_fast',
    outlets: 'many',
    noiseLevel: 'quiet',
    seatingComfort: 5,
    parking: true,
    studyFriendly: true,
    openLate: true,
    categoryTags: ['Best for Study', 'Specialty V60', 'Open Late'],
    espressoPrice: 1.4,
    spanishLattePrice: 2.2,
    v60Price: 2.8,
    photoUrls: [_photo('1501339847302-ac426a4a7cbb')],
    ratingSummary: {'average': 4.8, 'count': 120},
  ),
  Branch(
    id: 'sample_brew_lab',
    ownerId: 'demo_owner',
    cafeName: 'Brew Lab',
    branchName: 'Seef Mall',
    area: 'Seef',
    seatingCapacity: 60,
    openingHours: _hours('08:00', '01:00'),
    wifiTier: 'fast',
    outlets: 'few',
    noiseLevel: 'moderate',
    seatingComfort: 4,
    parking: true,
    studyFriendly: true,
    openLate: true,
    categoryTags: ['Specialty V60', 'Open Late'],
    espressoPrice: 1.2,
    spanishLattePrice: 2.0,
    v60Price: 2.5,
    photoUrls: [_photo('1554118811-1e0d58224f24')],
    ratingSummary: {'average': 4.5, 'count': 86},
  ),
  Branch(
    id: 'sample_saar_garden',
    ownerId: 'demo_owner',
    cafeName: 'Saar Garden Coffee',
    area: 'Saar',
    seatingCapacity: 35,
    openingHours: _hours('06:30', '21:00'),
    wifiTier: 'basic',
    outlets: 'none',
    noiseLevel: 'quiet',
    seatingComfort: 3,
    parking: true,
    outdoorSeating: true,
    espressoPrice: 1.0,
    spanishLattePrice: 1.8,
    photoUrls: [_photo('1559925393-8be0ec4767c8')],
    ratingSummary: {'average': 4.3, 'count': 40},
  ),
  Branch(
    id: 'sample_zallaq_shore',
    ownerId: 'demo_owner',
    cafeName: 'Shore Espresso',
    branchName: 'Zallaq',
    area: 'Zallaq',
    seatingCapacity: 28,
    openingHours: _hours('09:00', '00:00'),
    wifiTier: 'fast',
    outlets: 'few',
    noiseLevel: 'lively',
    seatingComfort: 2,
    outdoorSeating: true,
    openLate: true,
    espressoPrice: 1.6,
    spanishLattePrice: 2.5,
    v60Price: 3.0,
    photoUrls: [_photo('1453614512568-c4024d13c247')],
    ratingSummary: {'average': 4.6, 'count': 58},
  ),
  Branch(
    id: 'sample_night_owl',
    ownerId: 'demo_owner',
    cafeName: 'Night Owl Cafe',
    branchName: 'Juffair',
    area: 'Juffair',
    seatingCapacity: 40,
    openingHours: _hours('12:00', '03:00'),
    wifiTier: 'very_fast',
    outlets: 'many',
    noiseLevel: 'moderate',
    seatingComfort: 4,
    parking: true,
    studyFriendly: true,
    openLate: true,
    espressoPrice: 1.1,
    spanishLattePrice: 1.9,
    v60Price: 2.4,
    photoUrls: [_photo('1521017432531-fbd92d768814')],
    ratingSummary: {'average': 4.4, 'count': 73},
  ),
];

/// Uploads the sample branches to Firestore (run once, e.g. from a debug button).
/// Uses fixed IDs, so running it again just overwrites the same documents.
Future<void> uploadSampleBranches() async {
  final db = FirebaseFirestore.instance;
  final batch = db.batch();
  for (final b in sampleBranches) {
    batch.set(
        db.collection(ComparisonService.branchesCollection).doc(b.id), b.toMap());
  }
  await batch.commit();
}
