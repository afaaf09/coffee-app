import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/comparison_search/controllers/comparison_controller.dart';
import 'package:itcs444_coffee_app/comparison_search/screens/saved_lists_screen.dart';
import 'package:itcs444_coffee_app/comparison_search/screens/search_screen.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/comparison_matrix.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/list_name_dialog.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Side-by-side comparison of 2–3 cafés (with live ratings) + saved lists.
///
/// Works as a tab in the customer shell (`const CompareScreen()`, no app bar
/// because the shell has one) or as a pushed page (shows its own app bar).
class CompareScreen extends StatelessWidget {
  final bool openedFromSearch;
  const CompareScreen({super.key, this.openedFromSearch = false});

  void _pickCafes(BuildContext context) {
    if (openedFromSearch) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const SearchScreen(returnOnCompare: true)));
    }
  }

  void _openSavedLists(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SavedListsScreen()));
  }

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save(BuildContext context, ComparisonController c) async {
    final name = await askListName(context);
    if (name == null || !context.mounted) return;
    try {
      await c.saveCurrentComparison(name);
      if (context.mounted) _snack(context, 'Saved "$name"');
    } catch (e) {
      if (context.mounted) {
        _snack(context, e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final selected = c.selectedBranches;
    final isPushed = Navigator.of(context).canPop();

    return Scaffold(
      appBar: isPushed ? AppBar(title: const Text('Compare Cafés')) : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: selected.length < ComparisonController.minCompare
                ? _EmptyComparison(
                    key: const ValueKey('empty'),
                    selectedCount: selected.length,
                    onPick: () => _pickCafes(context),
                  )
                : Column(
                    key: ValueKey(selected.map((b) => b.id).join(',')),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Selected cafés (remove / add more)
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final b in selected)
                          InputChip(
                            label: Text(b.displayName,
                                style: const TextStyle(fontSize: 12)),
                            backgroundColor: AppColors.lightAccent,
                            side: BorderSide.none,
                            deleteIconColor: AppColors.primary,
                            onDeleted: () => c.toggleSelection(b.id),
                          ),
                        if (selected.length < ComparisonController.maxCompare)
                          ActionChip(
                            avatar: const Icon(Icons.add, size: 16),
                            label: const Text('Add café',
                                style: TextStyle(fontSize: 12)),
                            onPressed: () => _pickCafes(context),
                          ),
                      ]),
                      const SizedBox(height: 16),
                      ComparisonMatrix(
                        branches: selected,
                        ratings: selected.map(c.ratingFor).toList(),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _save(context, c),
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Save this comparison',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
          ),

          const SizedBox(height: 24),
          _SavedListsEntry(
            listCount: c.savedLists.length,
            favoriteCount: c.favoriteIds.length,
            onTap: () => _openSavedLists(context),
          ),

          // Quick access to the three most recent lists
          for (final s in c.savedLists.take(3))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Material(
                color: AppColors.lightAccent,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  leading: const Icon(Icons.bookmark, color: AppColors.primary),
                  title: Text(s.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText)),
                  subtitle: Text(
                    c.branchesOf(s).map((b) => b.displayName).join('  vs  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryText),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.primary),
                  onTap: c.branchesOf(s).length >= ComparisonController.minCompare
                      ? () {
                          c.loadSavedList(s);
                          _snack(context, 'Loaded "${s.name}"');
                        }
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyComparison extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onPick;
  const _EmptyComparison(
      {super.key, required this.selectedCount, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: [
        const Icon(Icons.compare_arrows, size: 48, color: AppColors.secondary),
        const SizedBox(height: 10),
        const Text('Compare cafés side by side',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary)),
        const SizedBox(height: 6),
        Text(
          selectedCount == 0
              ? 'Pick 2 or 3 cafés to compare prices, Wi-Fi, ratings and more.'
              : 'Pick at least one more café to compare.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24)),
          onPressed: onPick,
          icon: const Icon(Icons.search, size: 18),
          label: const Text('Find cafés'),
        ),
      ]),
    );
  }
}

class _SavedListsEntry extends StatelessWidget {
  final int listCount;
  final int favoriteCount;
  final VoidCallback onTap;
  const _SavedListsEntry({
    required this.listCount,
    required this.favoriteCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.lightAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.collections_bookmark_outlined,
                  color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Saved lists & favourites',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(
                    '$listCount comparison list(s) · $favoriteCount favourite café(s)',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.primary),
          ]),
        ),
      ),
    );
  }
}
