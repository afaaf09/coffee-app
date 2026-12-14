import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/branch.dart';
import '../../comparison_search/controllers/comparison_controller.dart';
import '../../comparison_search/widgets/cafe_card.dart';
import '../../themes/app_colors.dart';
import '../../analytics_ux/screens/cafe_reviews_screen.dart';

/// Customer "Explore" tab: a searchable list of cafe cards.
///
/// The search here is local to this screen, so it does not change the
/// query/filters used by the Search & Compare screens.
class ExploreCafeScreen extends StatefulWidget {
  const ExploreCafeScreen({super.key});

  @override
  State<ExploreCafeScreen> createState() => _ExploreCafeScreenState();
}

class _ExploreCafeScreenState extends State<ExploreCafeScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Branch b) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return b.cafeName.toLowerCase().contains(q) ||
        b.branchName.toLowerCase().contains(q) ||
        b.area.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ComparisonController>();
    final results = c.branches.where(_matches).toList()
      ..sort((a, b) => a.cafeName.compareTo(b.cafeName));

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search cafes or areas',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
        ),
      ),
      Expanded(child: _body(c, results)),
    ]);
  }

  Widget _body(ComparisonController c, List<Branch> results) {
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
          Text(
            _query.isEmpty ? 'No cafes yet' : 'No cafes match "$_query"',
            style: const TextStyle(color: AppColors.secondaryText),
          ),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final b = results[i];
        return CafeCard(
          branch: b,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CafeReviewsScreen(branch: b)),
          ),
        );
      },
    );
  }
}
