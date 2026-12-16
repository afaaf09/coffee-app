import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/analytics_ux/screens/cafe_reviews_screen.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/controllers/comparison_controller.dart';
import 'package:itcs444_coffee_app/comparison_search/models/saved_comparison.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/cafe_card.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/list_name_dialog.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/rating_chip.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Final Project – Saved Lists.
///
/// 1. Saved comparison lists: open, rename, replace with the current
///    comparison, delete (with Undo). Each café shows its live rating.
/// 2. Favourite cafés: every café the customer marked with ♥.
class SavedListsScreen extends StatelessWidget {
  const SavedListsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final favorites = c.favoriteBranches;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Lists')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(
            icon: Icons.bookmark_outline,
            title: 'Comparison lists',
            count: c.savedLists.length,
          ),
          if (c.savedLists.isEmpty)
            const _EmptyNote(
                'Compare 2–3 cafés and tap "Save this comparison" to keep '
                'lists like "Exam Study Spots".'),
          for (final s in c.savedLists)
            _SavedComparisonCard(list: s, branches: c.branchesOf(s)),
          const SizedBox(height: 24),
          _SectionHeader(
            icon: Icons.favorite_border,
            title: 'Favourite cafés',
            count: favorites.length,
          ),
          if (favorites.isEmpty)
            const _EmptyNote('Tap ♥ on any café in search to save it here.'),
          for (final b in favorites)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CafeCard(
                branch: b,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => CafeReviewsScreen(branch: b))),
                showFavoriteToggle: true,
                isFavorite: true,
                onFavoriteToggle: () => c.toggleFavorite(b.id),
                showCompareToggle: true,
                isSelected: c.isSelected(b.id),
                onCompareToggle: () {
                  final message = c.toggleSelection(b.id);
                  if (message != null) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(message)));
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  const _SectionHeader(
      {required this.icon, required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.primary)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.lightAccent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$count',
              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        ),
      ]),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final String text;
  const _EmptyNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
    );
  }
}

class _SavedComparisonCard extends StatelessWidget {
  final SavedComparison list;
  final List<Branch> branches; // cafés of the list that still exist
  const _SavedComparisonCard({required this.list, required this.branches});

  bool get _canOpen => branches.length >= ComparisonController.minCompare;

  void _snack(ScaffoldMessengerState messenger, String text,
      {SnackBarAction? action}) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _onAction(BuildContext context, String action) async {
    final c = context.read<ComparisonController>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case 'open':
          c.loadSavedList(list);
          Navigator.of(context).pop(); // back to the Compare screen
          _snack(messenger, 'Loaded "${list.name}"');
        case 'rename':
          final name = await askListName(context,
              title: 'Rename list', initial: list.name, action: 'Rename');
          if (name == null) return;
          await c.renameSavedList(list, name);
          _snack(messenger, 'Renamed to "$name"');
        case 'replace':
          await c.updateSavedListWithSelection(list);
          _snack(messenger, '"${list.name}" now has your current comparison');
        case 'delete':
          await c.deleteSavedList(list);
          _snack(
            messenger,
            'Deleted "${list.name}"',
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => c.restoreSavedList(list),
            ),
          );
      }
    } catch (e) {
      _snack(messenger, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final canReplace =
        c.selectedIds.length >= ComparisonController.minCompare;
    final missing = list.branchIds.length - branches.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _canOpen ? () => _onAction(context, 'open') : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.bookmark, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(list.name,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText)),
                ),
                PopupMenuButton<String>(
                  color: AppColors.background,
                  onSelected: (a) => _onAction(context, a),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'open',
                        enabled: _canOpen,
                        child: const Text('Open in Compare')),
                    const PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(
                        value: 'replace',
                        enabled: canReplace,
                        child: const Text('Replace with current comparison')),
                    const PopupMenuItem(
                        value: 'delete',
                        child:
                            Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ]),
              const SizedBox(height: 6),
              if (branches.isEmpty)
                const Text('These cafés are no longer available',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.secondaryText))
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final b in branches)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.lightAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(b.displayName,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.primaryText)),
                        const SizedBox(width: 6),
                        RatingChip(c.ratingFor(b), fontSize: 11),
                      ]),
                    ),
                ]),
              if (missing > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '$missing café(s) in this list were removed by their owner.',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.secondaryText),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
