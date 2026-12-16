import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/models/rating_info.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';
import 'package:itcs444_coffee_app/comparison_search/models/search_filters.dart';
import 'package:itcs444_coffee_app/comparison_search/services/comparison_service.dart';
import 'package:itcs444_coffee_app/comparison_search/services/rating_sync_service.dart';

/// State for search, filters, the 2–3 café comparison, live ratings,
/// saved comparison lists and favourite cafés.
///
/// Registered in main.dart with a ChangeNotifierProxyProvider, so it
/// follows the logged-in user from AuthController.
class ComparisonController extends ChangeNotifier {
  static const maxCompare = 3;
  static const minCompare = 2;

  final _service = ComparisonService();
  final _ratingSync = RatingSyncService();

  StreamSubscription<List<Branch>>? _branchSub;
  StreamSubscription<List<SavedComparison>>? _savedSub;
  StreamSubscription<Set<String>>? _favoritesSub;
  final Map<String, StreamSubscription<RatingInfo>> _ratingSubs = {};
  String? _uid;

  /// Active branches only (hidden branches are never shown to customers).
  List<Branch> branches = [];
  List<SavedComparison> savedLists = [];
  Set<String> favoriteIds = {};
  final Map<String, RatingInfo> _ratings = {};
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
    _cancelAll();
    branches = [];
    savedLists = [];
    favoriteIds = {};
    _ratings.clear();
    selectedIds.clear();
    filters = const SearchFilters();
    error = null;
    isLoading = uid != null;
    if (uid == null) return;

    _branchSub = _service.branchesStream().listen((list) {
      branches = list.where((b) => b.isActive).toList();
      // Drop selections whose branch was deleted or hidden.
      selectedIds.removeWhere((id) => branchById(id) == null);
      _updateRatingStreams();
      isLoading = false;
      error = null;
      notifyListeners();
    }, onError: (e) {
      error = 'Could not load cafés. Please try again.';
      isLoading = false;
      notifyListeners();
    });

    _savedSub = _service.savedListsStream(uid).listen((lists) {
      savedLists = lists;
      notifyListeners();
    }, onError: (_) {});

    _favoritesSub = _service.favoritesStream(uid).listen((ids) {
      favoriteIds = ids;
      notifyListeners();
    }, onError: (_) {});
  }

  void _cancelAll() {
    _branchSub?.cancel();
    _savedSub?.cancel();
    _favoritesSub?.cancel();
    for (final sub in _ratingSubs.values) {
      sub.cancel();
    }
    _ratingSubs.clear();
  }

  // ------------------------------------------------- dynamic rating sync ---

  /// Keeps one live reviews listener per branch.
  void _updateRatingStreams() {
    final ids = branches.map((b) => b.id).toSet();

    // Stop listening to branches that disappeared.
    for (final id in _ratingSubs.keys.where((k) => !ids.contains(k)).toList()) {
      _ratingSubs.remove(id)?.cancel();
      _ratings.remove(id);
    }

    // Start listening to new branches.
    for (final id in ids) {
      if (_ratingSubs.containsKey(id)) continue;
      _ratingSubs[id] = _ratingSync.watch(id).listen((info) {
        _ratings[id] = info;
        final branch = branchById(id);
        if (branch != null && RatingInfo.fromBranch(branch) != info) {
          _writeBack(id, info);
        }
        notifyListeners();
      }, onError: (_) {});
    }
  }

  /// Saves the fresh rating on the branch. Failures (e.g. security rules)
  /// are ignored because the live value is still shown in the app.
  Future<void> _writeBack(String branchId, RatingInfo info) async {
    try {
      await _ratingSync.writeSummary(branchId, info);
    } catch (e) {
      debugPrint('Rating sync skipped for $branchId: $e');
    }
  }

  /// Live rating for [b] (falls back to the summary stored on the branch).
  RatingInfo ratingFor(Branch b) => _ratings[b.id] ?? RatingInfo.fromBranch(b);

  // ------------------------------------------------------------- search ---

  List<Branch> get results {
    final list =
        branches.where((b) => filters.matches(b, ratingFor(b))).toList();
    switch (filters.sortBy) {
      case SortOption.name:
        list.sort((a, b) =>
            a.cafeName.toLowerCase().compareTo(b.cafeName.toLowerCase()));
      case SortOption.rating:
        list.sort((a, b) {
          final ra = ratingFor(a), rb = ratingFor(b);
          final byAverage = rb.average.compareTo(ra.average);
          return byAverage != 0 ? byAverage : rb.count.compareTo(ra.count);
        });
      case SortOption.price:
        list.sort((a, b) {
          final pa = a.avgDrinkPrice, pb = b.avgDrinkPrice;
          if (pa == 0 && pb == 0) return 0;
          if (pa == 0) return 1; // cafés without prices go last
          if (pb == 0) return -1;
          return pa.compareTo(pb);
        });
    }
    return list;
  }

  /// Areas that exist in the data (for the area filter chips).
  List<String> get areas =>
      branches.map((b) => b.area).where((a) => a.isNotEmpty).toSet().toList()
        ..sort();

  void setQuery(String query) {
    filters = filters.copyWith(query: query);
    notifyListeners();
  }

  void setSort(SortOption sort) {
    filters = filters.copyWith(sortBy: sort);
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
      return 'You can compare up to $maxCompare cafés';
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

  /// Names of the cafés in a saved list that still exist.
  List<Branch> branchesOf(SavedComparison list) =>
      list.branchIds.map(branchById).whereType<Branch>().toList();

  Future<void> saveCurrentComparison(String name) async {
    if (_uid == null) throw Exception('Please log in first');
    if (selectedIds.length < minCompare) {
      throw Exception('Select at least $minCompare cafés');
    }
    await _service.addSavedList(_uid!, name.trim(), [...selectedIds]);
  }

  /// Loads a saved list into the comparison (skips deleted branches).
  void loadSavedList(SavedComparison list) {
    selectedIds
      ..clear()
      ..addAll(branchesOf(list).map((b) => b.id).take(maxCompare));
    notifyListeners();
  }

  Future<void> renameSavedList(SavedComparison list, String name) async {
    if (_uid == null) return;
    await _service.renameSavedList(_uid!, list.id, name.trim());
  }

  /// Replaces the cafés in [list] with the cafés currently being compared.
  Future<void> updateSavedListWithSelection(SavedComparison list) async {
    if (_uid == null) throw Exception('Please log in first');
    if (selectedIds.length < minCompare) {
      throw Exception('Select at least $minCompare cafés first');
    }
    await _service.updateSavedListBranches(_uid!, list.id, [...selectedIds]);
  }

  Future<void> deleteSavedList(SavedComparison list) async {
    if (_uid == null) return;
    await _service.deleteSavedList(_uid!, list.id);
  }

  Future<void> restoreSavedList(SavedComparison list) async {
    if (_uid == null) return;
    await _service.restoreSavedList(_uid!, list);
  }

  // ---------------------------------------------------- favourite cafés ---

  bool isFavorite(String branchId) => favoriteIds.contains(branchId);

  List<Branch> get favoriteBranches =>
      branches.where((b) => favoriteIds.contains(b.id)).toList()
        ..sort((a, b) =>
            a.cafeName.toLowerCase().compareTo(b.cafeName.toLowerCase()));

  /// Adds/removes a favourite. Updates the screen at once, then saves.
  /// Returns an error message if saving failed.
  Future<String?> toggleFavorite(String branchId) async {
    if (_uid == null) return 'Please log in first';
    final makeFavorite = !favoriteIds.contains(branchId);
    favoriteIds = {...favoriteIds};
    makeFavorite ? favoriteIds.add(branchId) : favoriteIds.remove(branchId);
    notifyListeners();
    try {
      await _service.setFavorite(_uid!, branchId, makeFavorite);
      return null;
    } catch (e) {
      // Undo the change on screen if Firestore refused it.
      favoriteIds = {...favoriteIds};
      makeFavorite ? favoriteIds.remove(branchId) : favoriteIds.add(branchId);
      notifyListeners();
      return 'Could not update favourites';
    }
  }

  @override
  void dispose() {
    _cancelAll();
    super.dispose();
  }
}
