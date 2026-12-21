import 'package:cloud_firestore/cloud_firestore.dart';

/// A named list of 2–3 branches the customer saved (e.g. "Exam Study Spots").
/// Stored at: users/{uid}/savedComparisons/{id}
class SavedComparison {
  final String id;
  final String name;
  final List<String> branchIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SavedComparison({
    required this.id,
    required this.name,
    required this.branchIds,
    this.createdAt,
    this.updatedAt,
  });

  factory SavedComparison.fromMap(String id, Map<String, dynamic> m) =>
      SavedComparison(
        id: id,
        name: m['name'] ?? '',
        branchIds: List<String>.from(m['branchIds'] ?? []),
        createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
      );

  /// Data for a new list (or for restoring a deleted one with "Undo").
  Map<String, dynamic> toMap() => {
        'name': name,
        'branchIds': branchIds,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}
