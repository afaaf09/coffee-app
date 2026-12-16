import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/models/rating_info.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';

/// How search results are ordered.
enum SortOption { name, rating, price }

extension SortOptionLabel on SortOption {
  String get label => switch (this) {
        SortOption.name => 'Name (A–Z)',
        SortOption.rating => 'Top rated',
        SortOption.price => 'Lowest price',
      };
}

/// The current search text + filters (area, price range, study-friendly,
/// minimum rating) and sort order.
class SearchFilters {
  static const double minPriceLimit = 0;
  static const double maxPriceLimit = 5; // BHD
  static const ratingSteps = [0.0, 3.0, 3.5, 4.0, 4.5]; // 0 = any

  final String query;
  final String? area; // null = all areas
  final double minPrice;
  final double maxPrice;
  final bool studyFriendlyOnly;
  final double minRating; // 0 = any
  final SortOption sortBy;

  const SearchFilters({
    this.query = '',
    this.area,
    this.minPrice = minPriceLimit,
    this.maxPrice = maxPriceLimit,
    this.studyFriendlyOnly = false,
    this.minRating = 0,
    this.sortBy = SortOption.name,
  });

  bool get hasPriceFilter =>
      minPrice > minPriceLimit || maxPrice < maxPriceLimit;

  bool get hasRatingFilter => minRating > 0;

  /// Number of active filters (shown as a badge on the filter button).
  int get activeCount =>
      (area != null ? 1 : 0) +
      (hasPriceFilter ? 1 : 0) +
      (studyFriendlyOnly ? 1 : 0) +
      (hasRatingFilter ? 1 : 0);

  SearchFilters copyWith({
    String? query,
    String? area,
    bool clearArea = false,
    double? minPrice,
    double? maxPrice,
    bool? studyFriendlyOnly,
    double? minRating,
    SortOption? sortBy,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      area: clearArea ? null : (area ?? this.area),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      studyFriendlyOnly: studyFriendlyOnly ?? this.studyFriendlyOnly,
      minRating: minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  /// True if [b] passes every active filter. [rating] is the live rating.
  bool matches(Branch b, RatingInfo rating) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !b.displayName.toLowerCase().contains(q) &&
        !b.area.toLowerCase().contains(q)) {
      return false;
    }
    if (area != null && b.area != area) return false;
    if (hasPriceFilter) {
      final price = b.avgDrinkPrice;
      if (price == 0 || price < minPrice || price > maxPrice) return false;
    }
    if (studyFriendlyOnly && !b.studyFriendly) return false;
    if (hasRatingFilter &&
        (!rating.hasRatings || rating.average < minRating)) {
      return false;
    }
    return true;
  }
}
