import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../themes/app_colors.dart';
import '../models/cafe_review.dart';
import '../services/review_service.dart';
import 'package:intl/intl.dart';

/// Live customer-feedback analytics for the signed-in owner's branches.
/// Reservation analytics must be connected to the booking teammate's
/// confirmed Firestore schema; no demo reservation values are displayed.
class OwnerAnalyticsScreen extends StatefulWidget {
  const OwnerAnalyticsScreen({super.key});

  @override
  State<OwnerAnalyticsScreen> createState() => _OwnerAnalyticsScreenState();
}

class _OwnerAnalyticsScreenState extends State<OwnerAnalyticsScreen> {
  final ReviewService _reviews = ReviewService();
  String? _selectedBranchId;

  @override
  Widget build(BuildContext context) {
    final owner = context.watch<AuthController>().user;
    if (owner == null) {
      return const Center(child: Text('Please sign in to view analytics.'));
    }
    if (owner.role != 'owner') {
      return const Center(child: Text('Analytics are available to owners only.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('branches')
          .where('ownerId', isEqualTo: owner.id)
          .snapshots(),
      builder: (context, branchSnapshot) {
        if (branchSnapshot.hasError) {
          return const Center(child: Text('Unable to load your café branches.'));
        }
        if (!branchSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final branches = branchSnapshot.data!.docs
            .map((doc) => Branch.fromMap(doc.id, doc.data()))
            .toList();
        if (branches.isEmpty) {
          return const Center(child: Text('Create a café branch to view analytics.'));
        }
        final selectedId = branches.any((b) => b.id == _selectedBranchId)
            ? _selectedBranchId!
            : branches.first.id;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Your café's performance",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                      color: AppColors.primary)),
              const SizedBox(height: 6),
              const Text('Live customer feedback from Firebase',
                  style: TextStyle(color: AppColors.secondaryText)),
              const SizedBox(height: 22),
              DropdownButtonFormField<String>(
                key: ValueKey(selectedId),
                initialValue: selectedId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Café branch'),
                items: branches.map((branch) => DropdownMenuItem<String>(
                  value: branch.id,
                  child: Text('${branch.cafeName} — ${branch.branchName}',
                      overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedBranchId = value);
                },
              ),
              const SizedBox(height: 24),
              _section('Customer satisfaction'),
              const SizedBox(height: 12),
              StreamBuilder<List<CafeReview>>(
                key: ValueKey('reviews-$selectedId'),
                stream: _reviews.watchReviews(selectedId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _panel(const Text(
                      'Unable to load reviews. Check Firebase rules and connection.',
                    ));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final reviews = snapshot.data!;
                  if (reviews.isEmpty) {
                    return _panel(const Text('No customer reviews yet for this branch.'));
                  }
                  final summary = ReviewService.calculateSummary(reviews);
                  final avg = reviews.fold<double>(
                        0, (sum, review) => sum + review.overallRating,
                      ) / reviews.length;
                  final distribution = List<int>.filled(5, 0);
                  for (final review in reviews) {
                    final star = review.overallRating.round().clamp(1, 5);
                    distribution[star - 1]++;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: _stat('Average rating',
                            '${avg.toStringAsFixed(1)} / 5', Icons.star_rounded)),
                        const SizedBox(width: 12),
                        Expanded(child: _stat('Customer reviews',
                            '${reviews.length}', Icons.rate_review_outlined)),
                      ]),
                      const SizedBox(height: 14),
                      _panel(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Category ratings',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                                  color: AppColors.primary)),
                          const SizedBox(height: 16),
                          _rating('Coffee quality', (summary['coffeeQuality'] as num).toDouble()),
                          _rating('Wi-Fi reliability', (summary['wifiReliability'] as num).toDouble()),
                          _rating('Study vibe', (summary['studyVibe'] as num).toDouble()),
                          _rating('Value for money', (summary['valueForMoney'] as num).toDouble()),
                        ],
                      )),
                      const SizedBox(height: 14),
                      _panel(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rating distribution (rounded overall score)',
                              style: TextStyle(fontWeight: FontWeight.w600,
                                  color: AppColors.primary)),
                          const SizedBox(height: 12),
                          ...List.generate(5, (index) {
                            final stars = 5 - index;
                            final count = distribution[stars - 1];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(children: [
                                SizedBox(width: 48, child: Text('$stars star')),
                                Expanded(child: LinearProgressIndicator(
                                  minHeight: 9,
                                  value: count / reviews.length,
                                  backgroundColor: AppColors.lightAccent,
                                  color: AppColors.secondary,
                                )),
                                const SizedBox(width: 10),
                                SizedBox(width: 28, child: Text('$count')),
                              ]),
                            );
                          }),
                        ],
                      )),
                      const SizedBox(height: 20),
                      _section('Recent customer feedback'),
                      const SizedBox(height: 10),
                      ...reviews.take(5).map((review) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _panel(Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${review.customerName}  •  ${review.overallRating.toStringAsFixed(1)}/5',
                                style: const TextStyle(fontWeight: FontWeight.w600,
                                    color: AppColors.primary)),
                            const SizedBox(height: 4),
Text(
  DateFormat('dd MMM yyyy • h:mm a')
      .format(review.createdAt.toLocal()),
  style: const TextStyle(
    fontSize: 11,
    color: AppColors.secondaryText,
  ),
),
const SizedBox(height: 8),
Text(
  review.comment.trim().isEmpty
      ? 'No written comment.'
      : review.comment,
),
                          ],
                        )),
                      )),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              _section('Reservation analytics'),
              const SizedBox(height: 12),
              _panel(const Text(
                'Waiting for the bookings module Firebase integration. '
                'This section will display real booking totals, trends, '
                'cancellations, and occupancy after the booking teammate '
                'confirms the collection and field names. No demo metrics are shown.',
              )),
            ],
          ),
        );
      },
    );
  }

  Widget _section(String title) => Text(title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600,
          color: AppColors.primary));

  Widget _panel(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.background,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );

  Widget _stat(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: AppColors.background,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppColors.primary),
      const SizedBox(height: 10),
      Text(value, style: const TextStyle(fontSize: 23,
          fontWeight: FontWeight.w600, color: AppColors.primary)),
      const SizedBox(height: 5),
      Text(label, style: const TextStyle(fontSize: 11,
          color: AppColors.secondaryText)),
    ]),
  );

  Widget _rating(String label, double value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(children: [
      Row(children: [
        Expanded(child: Text(label)),
        Text('${value.toStringAsFixed(1)} / 5'),
      ]),
      const SizedBox(height: 7),
      LinearProgressIndicator(
        minHeight: 7,
        value: value / 5,
        backgroundColor: AppColors.lightAccent,
        color: AppColors.secondary,
      ),
    ]),
  );
}
