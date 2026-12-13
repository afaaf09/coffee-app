import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';
import '../services/review_service.dart';

class CafeRating extends StatefulWidget {
  final String branchId;

  const CafeRating({
    super.key,
    required this.branchId,
  });

  @override
  State<CafeRating> createState() => _CafeRatingState();
}

class _CafeRatingState extends State<CafeRating> {
  final _service = ReviewService();

  late Stream<Map<String, dynamic>> _summaryStream;

  @override
  void initState() {
    super.initState();
    _summaryStream = _service.watchSummary(widget.branchId);
  }

  @override
  void didUpdateWidget(covariant CafeRating oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.branchId != widget.branchId) {
      _summaryStream = _service.watchSummary(widget.branchId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _summaryStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Rating unavailable',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Text(
            'Loading rating...',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          );
        }

        final summary = snapshot.data!;
        final count = summary['count'] as int;

        final overall = (
          summary['coffeeQuality'] +
          summary['wifiReliability'] +
          summary['studyVibe'] +
          summary['valueForMoney']
        ) / 4;

        return Row(
          children: [
            const Icon(
              Icons.star_rounded,
              size: 17,
              color: AppColors.primary,
            ),

            const SizedBox(width: 4),

            Text(
              count == 0
                  ? 'Not rated yet'
                  : overall.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),

            if (count > 0) ...[
              const SizedBox(width: 5),

              Expanded(
                child: Text(
                  '($count reviews)',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}