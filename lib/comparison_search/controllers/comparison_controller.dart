import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';
import 'package:itcs444_coffee_app/comparison_search/models/search_filters.dart';
import 'package:itcs444_coffee_app/comparison_search/services/comparison_service.dart';

/// State for search, filters, the 2–3 cafe comparison and saved lists.
///
/// Register it in main.dart with a ChangeNotifierProxyProvider so it
/// follows the logged-in user from AuthController (see README.md).
class ComparisonController extends ChangeNotifier {
  static const maxCompare = 3;
  static const minCompare = 2;

  final _service = ComparisonService();
  StreamSubscription<List<Branch>>? _branchSub;
  StreamSubscription<List<SavedComparison>>? _savedSub;
  String? _uid;

  List<Branch> branches = [];
  List<SavedComparison> savedLists = [];
  SearchFilters filters = const SearchFilters();
  final List<String> selectedIds = [];
  bool isLoading = true;
  String? error;

  // ---------------------------------------------------------------- user ---

  /// Called by the ProxyProvider whenever the logged-in user changes.
  /// (No notifyListeners here: it runs during build. The streams notify.)
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _branchSub?.cancel();
    _savedSub?.cancel();
    branches = [];
    savedLists = [];
    selectedIds.clear();
    filters = const SearchFilters();
    error = null;
    isLoading = uid != null;
    if (uid == null) return;

    _branchSub = _service.branchesStream().listen((list) {
      branches = list;
      // Drop selections whose branch was deleted.
      selectedIds.removeWhere((id) => branchById(id) == null);
      isLoading = false;
      notifyListeners();
    }, onError: (e) {
      error = 'Could not load cafes: $e';
      isLoading = false;
      notifyListeners();
    });

    _savedSub = _service.savedListsStream(uid).listen((lists) {
      savedLists = lists;
      notifyListeners();
    }, onError: (_) {});
  }

  // ------------------------------------------------------------- search ---

  List<Branch> get results => branches.where(filters.matches).toList()
    ..sort((a, b) => a.cafeName.compareTo(b.cafeName));

  /// Areas that exist in the data (for the area filter chips).
  List<String> get areas =>
      branches.map((b) => b.area).where((a) => a.isNotEmpty).toSet().toList()
        ..sort();

  void setQuery(String query) {
    filters = filters.copyWith(query: query);
    notifyListeners();
  }

  void updateFilters(SearchFilters newFilters) {
    filters = newFilters;
    notifyListeners();
  }

  void resetFilters() {
    filters = const SearchFilters();
    notifyListeners();
  }

  // ---------------------------------------------------------- comparison ---

  Branch? branchById(String id) {
    for (final b in branches) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<Branch> get selectedBranches =>
      selectedIds.map(branchById).whereType<Branch>().toList();

  bool isSelected(String id) => selectedIds.contains(id);

  /// Adds/removes a branch. Returns an error message if the limit is reached.
  String? toggleSelection(String id) {
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else if (selectedIds.length >= maxCompare) {
      return 'You can compare up to $maxCompare cafes';
    } else {
      selectedIds.add(id);
    }
    notifyListeners();
    return null;
  }

  void clearSelection() {
    selectedIds.clear();
    notifyListeners();
  }

  // -------------------------------------------------------- saved lists ---

  Future<void> saveCurrentComparison(String name) async {
    if (_uid == null) throw Exception('Please log in first');
    if (selectedIds.length < minCompare) {
      throw Exception('Select at least $minCompare cafes');
    }
    await _service.addSavedList(_uid!, name.trim(), [...selectedIds]);
  }

  /// Loads a saved list into the comparison (skips deleted branches).
  void loadSavedList(SavedComparison list) {
    selectedIds
      ..clear()
      ..addAll(list.branchIds
          .where((id) => branchById(id) != null)
          .take(maxCompare));
    notifyListeners();
  }

  Future<void> deleteSavedList(String id) async {
    if (_uid == null) return;
    await _service.deleteSavedList(_uid!, id);
  }

  @override
  void dispose() {
    _branchSub?.cancel();
    _savedSub?.cancel();
    super.dispose();
  }
}
