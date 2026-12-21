import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';

/// Firestore access for the comparison & search module.
class ComparisonService {
  static const branchesCollection = 'branches';

  final _db = FirebaseFirestore.instance;

  /// All cafe branches (live). Filtering is done in the app, so no
  /// composite Firestore indexes are needed.
  Stream<List<Branch>> branchesStream() {
    return _db.collection(branchesCollection).snapshots().map((snap) =>
        snap.docs.map((d) => Branch.fromMap(d.id, d.data())).toList());
  }

  // ------------------------------------------------ saved comparison lists

  CollectionReference<Map<String, dynamic>> _saved(String uid) =>
      _db.collection('users').doc(uid).collection('savedComparisons');

  /// The user's saved comparison lists, newest first.
  Stream<List<SavedComparison>> savedListsStream(String uid) {
    return _saved(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => SavedComparison.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> addSavedList(String uid, String name, List<String> branchIds) {
    final list = SavedComparison(id: '', name: name, branchIds: branchIds);
    return _saved(uid).add(list.toMap());
  }

  Future<void> renameSavedList(String uid, String id, String name) =>
      _saved(uid).doc(id).update({
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> updateSavedListBranches(
          String uid, String id, List<String> branchIds) =>
      _saved(uid).doc(id).update({
        'branchIds': branchIds,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteSavedList(String uid, String id) =>
      _saved(uid).doc(id).delete();

  /// Puts a deleted list back with the same id ("Undo").
  Future<void> restoreSavedList(String uid, SavedComparison list) =>
      _saved(uid).doc(list.id).set(list.toMap());

  // ------------------------------------------------------ favourite cafés

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _db.collection('users').doc(uid).collection('favoriteCafes');

  /// IDs of the branches the user marked as favourite.
  Stream<Set<String>> favoritesStream(String uid) => _favorites(uid)
      .snapshots()
      .map((snap) => snap.docs.map((d) => d.id).toSet());

  Future<void> setFavorite(String uid, String branchId, bool favorite) =>
      favorite
          ? _favorites(uid)
              .doc(branchId)
              .set({'addedAt': FieldValue.serverTimestamp()})
          : _favorites(uid).doc(branchId).delete();
}
