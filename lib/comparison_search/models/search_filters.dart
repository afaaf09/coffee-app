import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';

/// The current search text + filter values (area, price range, study-friendly).
class SearchFilters {
  static const double minPriceLimit = 0;
  static const double maxPriceLimit = 5; // BHD

  final String query;
  final String? area; // null = all areas
  final double minPrice;
  final double maxPrice;
  final bool studyFriendlyOnly;

  const SearchFilters({
    this.query = '',
    this.area,
    this.minPrice = minPriceLimit,
    this.maxPrice = maxPriceLimit,
    this.studyFriendlyOnly = false,
  });

  bool get hasPriceFilter =>
      minPrice > minPriceLimit || maxPrice < maxPriceLimit;

  /// Number of active filters (shown as a badge on the filter button).
  int get activeCount =>
      (area != null ? 1 : 0) +
      (hasPriceFilter ? 1 : 0) +
      (studyFriendlyOnly ? 1 : 0);

  SearchFilters copyWith({
    String? query,
    String? area,
    bool clearArea = false,
    double? minPrice,
    double? maxPrice,
    bool? studyFriendlyOnly,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      area: clearArea ? null : (area ?? this.area),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      studyFriendlyOnly: studyFriendlyOnly ?? this.studyFriendlyOnly,
    );
  }

  /// True if [b] passes every active filter.
  bool matches(Branch b) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !b.displayName.toLowerCase().contains(q) &&
        !b.area.toLowerCase().contains(q)) {
      return false;
    }
    if (area != null && b.area != area) return false;
    if (hasPriceFilter) {
      final price = b.averagePrice;
      if (price == 0 || price < minPrice || price > maxPrice) return false;
    }
    if (studyFriendlyOnly && !b.studyFriendly) return false;
    return true;
  }
}
