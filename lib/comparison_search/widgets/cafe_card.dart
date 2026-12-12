import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/comparison_search/widgets/branch_photo.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Cafe card used in search results (and reusable on the dashboards).
///
/// [onTap] lets other screens open their own branch details page.
/// Set [showCompareToggle] to show the "add to comparison" button.
class CafeCard extends StatelessWidget {
  final Branch branch;
  final VoidCallback? onTap;
  final bool showCompareToggle;
  final bool isSelected;
  final VoidCallback? onCompareToggle;

  const CafeCard({
    super.key,
    required this.branch,
    this.onTap,
    this.showCompareToggle = false,
    this.isSelected = false,
    this.onCompareToggle,
  });

  @override
  Widget build(BuildContext context) {
    final rating = branch.averageRating;
    final price = branch.averagePrice;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(children: [
            BranchPhoto(branch.coverPhoto, width: 84, height: 84),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    branch.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.secondaryText),
                    Flexible(
                      child: Text(
                        branch.area.isEmpty ? '—' : branch.area,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText),
                      ),
                    ),
                    if (rating != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.star_rounded,
                          size: 15, color: AppColors.secondary),
                      Text(rating.toStringAsFixed(1),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.primaryText)),
                    ],
                  ]),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    _Tag(icon: Icons.wifi, text: branch.wifiLabel),
                    if (branch.studyFriendly)
                      const _Tag(icon: Icons.menu_book_outlined, text: 'Study'),
                    if (branch.openLate)
                      const _Tag(icon: Icons.nightlight_outlined, text: 'Late'),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    price > 0
                        ? '${formatBhd(price)} BHD avg'
                        : 'Prices not set',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            if (showCompareToggle)
              IconButton(
                tooltip: isSelected ? 'Remove from comparison' : 'Add to comparison',
                onPressed: onCompareToggle,
                icon: Icon(
                  isSelected ? Icons.check_circle : Icons.add_circle_outline,
                  color: isSelected ? AppColors.primary : AppColors.secondary,
                  size: 28,
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Tag({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: AppColors.secondary),
        const SizedBox(width: 4),
        Text(text,
            style: const TextStyle(fontSize: 11, color: AppColors.primaryText)),
      ]),
    );
  }
}
