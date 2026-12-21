import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/comparison_search/models/rating_info.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Small "★ 4.3 (12)" label, or "New" when a café has no reviews yet.
class RatingChip extends StatelessWidget {
  final RatingInfo rating;
  final double fontSize;
  const RatingChip(this.rating, {super.key, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    if (!rating.hasRatings) {
      return Text('New',
          style: TextStyle(
              fontSize: fontSize - 1,
              fontWeight: FontWeight.w500,
              color: AppColors.secondary));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.star_rounded, size: fontSize + 3, color: AppColors.primary),
      const SizedBox(width: 2),
      Text(rating.label,
          style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: AppColors.primary)),
      if (rating.count > 0)
        Text(' (${rating.count})',
            style: TextStyle(
                fontSize: fontSize - 2, color: AppColors.secondaryText)),
    ]);
  }
}
