import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';

// Reads and writes user profiles and café branches in Firestore.
// Photos are stored as Base64 strings inside the documents (see ImageHelper),
// so we check the size before saving: Firestore documents are limited to 1 MB.
// Add the 
class ProfileService {
  final _db = FirebaseFirestore.instance;
  static const _maxPhotoBytes = 900 * 1024;

  CollectionReference<Map<String, dynamic>> get _branches =>
      _db.collection('branches');

  Future<void> updateUser(AppUser user) async {
    _checkSize([user.profilePhotoUrl, ...user.favoriteDrinkPhotos]);
    await _db
        .collection('users')
        .doc(user.id)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Stream<List<Branch>> watchOwnerBranches(String ownerId) => _branches
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((s) => s.docs.map((d) => Branch.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.cafeName.toLowerCase().compareTo(b.cafeName.toLowerCase())));

  // Creates the branch when it has no id yet, otherwise updates it.
  Future<void> saveBranch(Branch branch) async {
    _checkSize([...branch.photoUrls, ...branch.menuPhotoUrls]);
    final data = branch.toMap()
      // The rating summary is maintained by the reviews feature, never by this form.
      ..remove('ratingSummary');
    if (branch.id.isEmpty) {
      await _branches.add({...data, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await _branches.doc(branch.id).set(
        {...data, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    }
  }

  Future<void> setBranchActive(String branchId, bool active) =>
      _branches.doc(branchId).update({'isActive': active});

  Future<void> deleteBranch(String branchId) => _branches.doc(branchId).delete();

  void _checkSize(List<String> photos) {
    final total = photos.fold<int>(0, (total, p) => total + p.length);
    if (total > _maxPhotoBytes) {
      throw Exception('Photos are too large to save. Remove one or two and try again.');
    }
  }
}
