import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/controllers/comparison_controller.dart';
import 'package:itcs444_coffee_app/comparison_search/models/search_filters.dart';
import 'package:itcs444_coffee_app/comparison_search/screens/compare_screen.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/cafe_card.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/filter_sheet.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Smart search & multi-parameter filtering (customers AND cafe owners).
///
/// Customers can also tick 2–3 cafes and open the comparison.
/// Pass [onOpenBranch] to open your own branch details page on tap.
class SearchScreen extends StatefulWidget {
  final void Function(Branch branch)? onOpenBranch;
  const SearchScreen({super.key, this.onOpenBranch});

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

  void _toggle(ComparisonController c, String id) {
    final message = c.toggleSelection(id);
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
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
      appBar: AppBar(title: const Text('Find Cafes')),
      body: Column(children: [
        // Search field + filter button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: c.setQuery,
                decoration: InputDecoration(
                  hintText: 'Search by cafe, branch or area',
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
          _ActiveFilters(
            filters: c.filters,
            onChanged: c.updateFilters,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(children: [
            Text(
              c.isLoading ? 'Loading…' : '${results.length} cafe(s) found',
              style:
                  const TextStyle(color: AppColors.secondaryText, fontSize: 13),
            ),
            const Spacer(),
            if (isCustomer)
              const Text('Tap + to compare',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
          ]),
        ),
        Expanded(child: _results(c, results, isCustomer)),
      ]),
      bottomNavigationBar: isCustomer && c.selectedIds.isNotEmpty
          ? _CompareTray(controller: c)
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
          const Text('No cafes match your search',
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
          showCompareToggle: isCustomer,
          isSelected: c.isSelected(b.id),
          onCompareToggle: () => _toggle(c, b.id),
          onTap: widget.onOpenBranch != null
              ? () => widget.onOpenBranch!(b)
              : (isCustomer ? () => _toggle(c, b.id) : null),
        );
      },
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
              '${f.minPrice.toStringAsFixed(1)}–${f.maxPrice.toStringAsFixed(1)} BHD',
              () => onChanged(f.copyWith(
                minPrice: SearchFilters.minPriceLimit,
                maxPrice: SearchFilters.maxPriceLimit,
              )),
            ),
          if (f.studyFriendlyOnly)
            _chip('Study-friendly',
                () => onChanged(f.copyWith(studyFriendlyOnly: false))),
        ],
      ),
    );
  }
}

/// Bottom bar showing how many cafes are selected for comparison.
class _CompareTray extends StatelessWidget {
  final ComparisonController controller;
  const _CompareTray({required this.controller});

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
                  ready ? 'Ready to compare' : 'Select at least 2 cafes',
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
            onPressed: ready
                ? () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const CompareScreen(openedFromSearch: true)))
                : null,
            child: const Text('Compare'),
          ),
        ]),
      ),
    );
  }
}
