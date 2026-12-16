import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/analytics_ux/screens/cafe_reviews_screen.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/controllers/comparison_controller.dart';
import 'package:itcs444_coffee_app/comparison_search/models/search_filters.dart';
import 'package:itcs444_coffee_app/comparison_search/screens/compare_screen.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/cafe_card.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/filter_sheet.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Smart search & multi-parameter filtering (customers AND café owners).
///
/// Customers can also tick 2–3 cafés to compare and tap ♥ to save favourites.
/// Tapping a card opens the café's reviews page (Student 5), unless
/// [onOpenBranch] is given.
class SearchScreen extends StatefulWidget {
  final void Function(Branch branch)? onOpenBranch;

  /// True when opened from the Compare screen: "Compare" then goes back to it.
  final bool returnOnCompare;

  const SearchScreen({super.key, this.onOpenBranch, this.returnOnCompare = false});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Keep the text box in sync with a query typed earlier.
    _search.text = context.read<ComparisonController>().filters.query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _toggleCompare(ComparisonController c, String id) {
    final message = c.toggleSelection(id);
    if (message != null) _snack(message);
  }

  Future<void> _toggleFavorite(ComparisonController c, String id) async {
    final message = await c.toggleFavorite(id);
    if (message != null && mounted) _snack(message);
  }

  void _openBranch(Branch b) {
    if (widget.onOpenBranch != null) {
      widget.onOpenBranch!(b);
    } else {
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CafeReviewsScreen(branch: b)));
    }
  }

  Future<void> _openFilters(ComparisonController c) async {
    final result =
        await showFilterSheet(context, current: c.filters, areas: c.areas);
    if (result != null) c.updateFilters(result);
  }

  void _clearAll(ComparisonController c) {
    _search.clear();
    c.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final isCustomer = context.watch<AuthController>().role == 'customer';
    final results = c.results;

    return Scaffold(
      appBar: AppBar(title: const Text('Find Cafés')),
      body: Column(children: [
        // Search field + filter button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: c.setQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by café, branch or area',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            c.setQuery('');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            _FilterButton(
              activeCount: c.filters.activeCount,
              onTap: () => _openFilters(c),
            ),
          ]),
        ),
        if (c.filters.activeCount > 0)
          _ActiveFilters(filters: c.filters, onChanged: c.updateFilters),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          child: Row(children: [
            Text(
              c.isLoading ? 'Loading…' : '${results.length} café(s) found',
              style:
                  const TextStyle(color: AppColors.secondaryText, fontSize: 13),
            ),
            const Spacer(),
            _SortButton(current: c.filters.sortBy, onSelected: c.setSort),
          ]),
        ),
        Expanded(child: _results(c, results, isCustomer)),
      ]),
      bottomNavigationBar: isCustomer && c.selectedIds.isNotEmpty
          ? _CompareTray(
              controller: c,
              onCompare: () {
                if (widget.returnOnCompare) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          const CompareScreen(openedFromSearch: true)));
                }
              },
            )
          : null,
    );
  }

  Widget _results(
      ComparisonController c, List<Branch> results, bool isCustomer) {
    if (c.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(c.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red)),
        ),
      );
    }
    if (results.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.search_off, size: 56, color: AppColors.secondary),
          const SizedBox(height: 10),
          const Text('No cafés match your search',
              style: TextStyle(color: AppColors.secondaryText)),
          TextButton(
            onPressed: () => _clearAll(c),
            child: const Text('Clear search & filters'),
          ),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final b = results[i];
        return CafeCard(
          branch: b,
          onTap: () => _openBranch(b),
          showCompareToggle: isCustomer,
          isSelected: c.isSelected(b.id),
          onCompareToggle: () => _toggleCompare(c, b.id),
          showFavoriteToggle: isCustomer,
          isFavorite: c.isFavorite(b.id),
          onFavoriteToggle: () => _toggleFavorite(c, b.id),
        );
      },
    );
  }
}

class _SortButton extends StatelessWidget {
  final SortOption current;
  final ValueChanged<SortOption> onSelected;
  const _SortButton({required this.current, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortOption>(
      tooltip: 'Sort results',
      initialValue: current,
      onSelected: onSelected,
      color: AppColors.background,
      itemBuilder: (_) => [
        for (final s in SortOption.values)
          PopupMenuItem(value: s, child: Text(s.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.sort, size: 18, color: AppColors.secondary),
          const SizedBox(width: 4),
          Text(current.label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary)),
        ]),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final int activeCount;
  final VoidCallback onTap;
  const _FilterButton({required this.activeCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: activeCount > 0,
      label: Text('$activeCount'),
      backgroundColor: AppColors.secondary,
      child: Material(
        color: activeCount > 0 ? AppColors.primary : AppColors.lightAccent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(
              Icons.tune,
              color: activeCount > 0 ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Removable chips showing the filters that are currently on.
class _ActiveFilters extends StatelessWidget {
  final SearchFilters filters;
  final ValueChanged<SearchFilters> onChanged;
  const _ActiveFilters({required this.filters, required this.onChanged});

  Widget _chip(String label, VoidCallback onDeleted) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InputChip(
          label: Text(label, style: const TextStyle(fontSize: 12)),
          backgroundColor: AppColors.lightAccent,
          side: BorderSide.none,
          deleteIconColor: AppColors.primary,
          onDeleted: onDeleted,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final f = filters;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (f.area != null)
            _chip(f.area!, () => onChanged(f.copyWith(clearArea: true))),
          if (f.hasPriceFilter)
            _chip(
              '${f.minPrice.toStringAsFixed(1)}–${f.maxPrice.toStringAsFixed(1)} BD',
              () => onChanged(f.copyWith(
                minPrice: SearchFilters.minPriceLimit,
                maxPrice: SearchFilters.maxPriceLimit,
              )),
            ),
          if (f.hasRatingFilter)
            _chip('★ ${f.minRating.toStringAsFixed(1)}+',
                () => onChanged(f.copyWith(minRating: 0))),
          if (f.studyFriendlyOnly)
            _chip('Study-friendly',
                () => onChanged(f.copyWith(studyFriendlyOnly: false))),
        ],
      ),
    );
  }
}

/// Bottom bar showing how many cafés are selected for comparison.
class _CompareTray extends StatelessWidget {
  final ComparisonController controller;
  final VoidCallback onCompare;
  const _CompareTray({required this.controller, required this.onCompare});

  @override
  Widget build(BuildContext context) {
    final count = controller.selectedIds.length;
    final ready = count >= ComparisonController.minCompare;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count of ${ComparisonController.maxCompare} selected',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryText)),
                Text(
                  ready ? 'Ready to compare' : 'Select at least 2 cafés',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: controller.clearSelection,
            child: const Text('Clear'),
          ),
          const SizedBox(width: 6),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24)),
            onPressed: ready ? onCompare : null,
            child: const Text('Compare'),
          ),
        ]),
      ),
    );
  }
}
