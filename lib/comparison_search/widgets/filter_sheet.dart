import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/comparison_search/models/search_filters.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Opens the filter bottom sheet. Returns the new filters, or null if closed.
Future<SearchFilters?> showFilterSheet(
  BuildContext context, {
  required SearchFilters current,
  required List<String> areas,
}) {
  return showModalBottomSheet<SearchFilters>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FilterSheet(initial: current, areas: areas),
  );
}

/// Multi-parameter filters: area, drink price range, study-friendliness.
class FilterSheet extends StatefulWidget {
  final SearchFilters initial;
  final List<String> areas;
  const FilterSheet({super.key, required this.initial, required this.areas});

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late SearchFilters _filters = widget.initial;

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            )),
      );

  Widget _areaChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.lightAccent,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.primaryText,
        fontWeight: FontWeight.w500,
      ),
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _filters;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('Filters',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  )),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    setState(() => _filters = SearchFilters(query: f.query)),
                child: const Text('Reset'),
              ),
            ]),

            // Area
            _label('Area'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _areaChip('All areas', f.area == null,
                  () => setState(() => _filters = f.copyWith(clearArea: true))),
              for (final a in widget.areas)
                _areaChip(a, f.area == a,
                    () => setState(() => _filters = f.copyWith(area: a))),
            ]),

            // Price range
            _label('Average drink price'),
            Text(
              '${f.minPrice.toStringAsFixed(1)} – ${f.maxPrice.toStringAsFixed(1)} BHD',
              style: const TextStyle(
                  color: AppColors.secondary, fontWeight: FontWeight.w600),
            ),
            RangeSlider(
              values: RangeValues(f.minPrice, f.maxPrice),
              min: SearchFilters.minPriceLimit,
              max: SearchFilters.maxPriceLimit,
              divisions: 50,
              labels: RangeLabels(
                f.minPrice.toStringAsFixed(1),
                f.maxPrice.toStringAsFixed(1),
              ),
              onChanged: (v) => setState(() => _filters =
                  f.copyWith(minPrice: v.start, maxPrice: v.end)),
            ),

            // Study-friendliness
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Study-friendly only'),
              subtitle: const Text('Cafes marked as good for studying',
                  style: TextStyle(color: AppColors.secondaryText)),
              value: f.studyFriendlyOnly,
              onChanged: (v) =>
                  setState(() => _filters = f.copyWith(studyFriendlyOnly: v)),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _filters),
                child: const Text('Show results'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
