import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/controllers/comparison_controller.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';
import 'package:itcs444_coffee_app/comparison_search/screens/search_screen.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/comparison_matrix.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Side-by-side comparison of 2–3 cafes + Saved Comparison Lists.
///
/// Can be used as a tab in the customer shell (`const CompareScreen()`)
/// or opened from the search screen.
class CompareScreen extends StatelessWidget {
  final bool openedFromSearch;
  const CompareScreen({super.key, this.openedFromSearch = false});

  void _pickCafes(BuildContext context) {
    if (openedFromSearch) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const SearchScreen()));
    }
  }

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save(BuildContext context, ComparisonController c) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save comparison'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. Exam Study Spots'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, nameCtrl.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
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

  Future<void> _delete(
      BuildContext context, ComparisonController c, SavedComparison s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete list?'),
        content: Text('"${s.name}" will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await c.deleteSavedList(s.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final selected = c.selectedBranches;

    return Scaffold(
      appBar: AppBar(title: const Text('Compare Cafes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (selected.length < ComparisonController.minCompare)
            _EmptyComparison(
              selectedCount: selected.length,
              onPick: () => _pickCafes(context),
            )
          else ...[
            // Selected cafes (remove / add more)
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
                  label: const Text('Add cafe', style: TextStyle(fontSize: 12)),
                  onPressed: () => _pickCafes(context),
                ),
            ]),
            const SizedBox(height: 16),
            ComparisonMatrix(branches: selected),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _save(context, c),
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Save this comparison'),
              ),
            ),
          ],

          // Saved Comparison Lists
          const SizedBox(height: 28),
          const Text('Saved Comparison Lists',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              )),
          const SizedBox(height: 12),
          if (c.savedLists.isEmpty)
            const Text('No saved lists yet.',
                style: TextStyle(color: AppColors.secondaryText)),
          for (final s in c.savedLists)
            _SavedListTile(
              list: s,
              branchNames: s.branchIds
                  .map(c.branchById)
                  .whereType<Branch>()
                  .map((b) => b.displayName)
                  .toList(),
              onOpen: () {
                c.loadSavedList(s);
                _snack(context, 'Loaded "${s.name}"');
              },
              onDelete: () => _delete(context, c, s),
            ),
        ],
      ),
    );
  }
}

class _EmptyComparison extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onPick;
  const _EmptyComparison({required this.selectedCount, required this.onPick});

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
        Text(
          selectedCount == 0
              ? 'Pick 2 or 3 cafes to compare prices, Wi-Fi, study vibe and more.'
              : 'Pick at least one more cafe to compare.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.secondaryText),
        ),
        const SizedBox(height: 14),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 28)),
          onPressed: onPick,
          child: const Text('Choose cafes'),
        ),
      ]),
    );
  }
}

class _SavedListTile extends StatelessWidget {
  final SavedComparison list;
  final List<String> branchNames;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  const _SavedListTile({
    required this.list,
    required this.branchNames,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: const Icon(Icons.bookmark, color: AppColors.primary),
        title: Text(list.name,
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: AppColors.primaryText)),
        subtitle: Text(
          branchNames.isEmpty
              ? 'These cafes are no longer available'
              : branchNames.join('  vs  '),
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
        ),
        onTap: branchNames.length >= ComparisonController.minCompare
            ? onOpen
            : null,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
