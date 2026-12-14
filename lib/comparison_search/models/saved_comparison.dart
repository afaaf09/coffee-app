import 'package:cloud_firestore/cloud_firestore.dart';

/// A named list of 2–3 branches the customer saved (e.g. "Exam Study Spots").
/// Stored at: users/{uid}/savedComparisons/{id}
class SavedComparison {
  final String id;
  final String name;
  final List<String> branchIds;
  final DateTime? createdAt;

  SavedComparison({
    required this.id,
    required this.name,
    required this.branchIds,
    this.createdAt,
  });

  factory SavedComparison.fromMap(String id, Map<String, dynamic> m) =>
      SavedComparison(
        id: id,
        name: m['name'] ?? '',
        branchIds: List<String>.from(m['branchIds'] ?? []),
        createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'branchIds': branchIds,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
