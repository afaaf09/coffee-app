import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/branch_photo.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// One row of the matrix: a label, one value per cafe, and the best column.
class _MatrixRow {
  final String label;
  final List<String> values;
  final int? bestIndex;
  _MatrixRow(this.label, this.values, [this.bestIndex]);
}

/// Side-by-side comparison of 2–3 branches.
/// Rows = metrics, columns = cafes. The best value in a row is highlighted.
class ComparisonMatrix extends StatelessWidget {
  final List<Branch> branches;
  const ComparisonMatrix({super.key, required this.branches});

  static const _labelColumn = FixedColumnWidth(92);

  /// Index of the best value, or null if there is a tie / nothing to compare.
  /// [ignoreZero] skips 0 values (e.g. a drink that is not served).
  static int? bestIndex(List<num> values,
      {required bool lowerIsBetter, bool ignoreZero = false}) {
    int? best;
    var tie = false;
    for (var i = 0; i < values.length; i++) {
      if (ignoreZero && values[i] <= 0) continue;
      if (best == null) {
        best = i;
        continue;
      }
      final diff = values[i].compareTo(values[best]);
      final better = lowerIsBetter ? diff < 0 : diff > 0;
      if (better) {
        best = i;
        tie = false;
      } else if (diff == 0) {
        tie = true;
      }
    }
    return tie ? null : best;
  }

  List<String> _each(String Function(Branch) f) => branches.map(f).toList();
  List<num> _nums(num Function(Branch) f) => branches.map(f).toList();
  String _yesNo(bool v) => v ? '✓ Yes' : '✗ No';

  _MatrixRow _priceRow(String label, double Function(Branch) price) =>
      _MatrixRow(
        label,
        _each((b) => formatBhd(price(b))),
        bestIndex(_nums(price), lowerIsBetter: true, ignoreZero: true),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          _group('Drink Pricing (BHD)', [
            _priceRow('Spanish Latte', (b) => b.spanishLattePrice),
            _priceRow('Espresso', (b) => b.espressoPrice),
            _priceRow('V60 pour-over', (b) => b.v60Price),
          ]),
          _group('Work & Study', [
            _MatrixRow('Wi-Fi speed', _each((b) => b.wifiLabel),
                bestIndex(_nums((b) => b.wifiRank), lowerIsBetter: false)),
            _MatrixRow('Power outlets', _each((b) => b.outletsLabel),
                bestIndex(_nums((b) => b.outletsRank), lowerIsBetter: false)),
            _MatrixRow('Noise level', _each((b) => b.noiseLabel),
                bestIndex(_nums((b) => b.noiseRank), lowerIsBetter: true)),
            _MatrixRow('Seating comfort', _each((b) => b.comfortLabel),
                bestIndex(_nums((b) => b.seatingComfort), lowerIsBetter: false)),
          ]),
          _group('Convenience', [
            _MatrixRow('Parking', _each((b) => _yesNo(b.parking))),
            _MatrixRow('Outdoor seating', _each((b) => _yesNo(b.outdoorSeating))),
            _MatrixRow('Hours today', _each((b) => b.todayHours)),
          ]),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.lightAccent,
                  border: Border.all(color: AppColors.primary),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              const Text('Best value in each row',
                  style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Table(
      columnWidths: const {0: _labelColumn},
      children: [
        TableRow(children: [
          const SizedBox(),
          for (final b in branches)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(children: [
                BranchPhoto(b.coverPhoto, width: 56, height: 56, radius: 10),
                const SizedBox(height: 6),
                Text(
                  b.displayName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
              ]),
            ),
        ]),
      ],
    );
  }

  Widget _group(String title, List<_MatrixRow> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          color: AppColors.lightAccent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              )),
        ),
        Table(
          columnWidths: const {0: _labelColumn},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (final row in rows)
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(row.label,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText)),
                  ),
                  for (var i = 0; i < branches.length; i++)
                    _valueCell(row.values[i], row.bestIndex == i),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _valueCell(String value, bool isBest) {
    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: isBest
          ? BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isBest ? FontWeight.w700 : FontWeight.w400,
          color: isBest ? AppColors.primary : AppColors.primaryText,
        ),
      ),
    );
  }
}
