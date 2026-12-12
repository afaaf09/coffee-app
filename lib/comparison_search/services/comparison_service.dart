import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';

/// Firestore access for the comparison & search module.
class ComparisonService {
  /// Change this if the team stores branches in a different collection.
  static const branchesCollection = 'branches';

  final _db = FirebaseFirestore.instance;

  /// All cafe branches (live). Filtering is done in the app, so no
  /// composite Firestore indexes are needed.
  Stream<List<Branch>> branchesStream() {
    return _db.collection(branchesCollection).snapshots().map((snap) =>
        snap.docs.map((d) => Branch.fromMap(d.id, d.data())).toList());
  }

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

  Future<void> deleteSavedList(String uid, String id) =>
      _saved(uid).doc(id).delete();
}
