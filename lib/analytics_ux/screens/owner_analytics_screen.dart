import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../themes/app_colors.dart';
import '../models/cafe_review.dart';
import '../services/review_service.dart';

/// Live owner branches + reviews. Reservation metrics are intentionally
/// unavailable until the booking module's collection/schema is agreed.
class OwnerAnalyticsScreen extends StatefulWidget {
  const OwnerAnalyticsScreen({super.key});

  @override
  State<OwnerAnalyticsScreen> createState() => _OwnerAnalyticsScreenState();
}

class _OwnerAnalyticsScreenState extends State<OwnerAnalyticsScreen> {
  String? _selectedBranchId;
  String _period = 'week';
  DateTime _selectedDate = DateTime.now();
  String _timeSlot = '18:00';
  final ReviewService _reviews = ReviewService();

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (date != null && mounted) setState(() => _selectedDate = date);
  }

  @override
  Widget build(BuildContext context) {
    final owner = context.watch<AuthController>().user;
    if (owner == null) {
      return const Center(child: Text('Sign in as a cafe owner to view analytics.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('branches')
          .where('ownerId', isEqualTo: owner.id)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _message('Could not load branches. Check your connection and Firestore permissions.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final branches = snapshot.data!.docs
            .map((doc) => Branch.fromMap(doc.id, doc.data()))
            .toList();
        if (branches.isEmpty) {
          return _message('No cafe branches are linked to your owner account yet.');
        }

        // A deleted branch must not remain selected.
        final ids = branches.map((branch) => branch.id).toSet();
        final selectedId = ids.contains(_selectedBranchId)
            ? _selectedBranchId!
            : branches.first.id;
        final selectedBranch = branches.firstWhere((branch) => branch.id == selectedId);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Your cafe's performance",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                      color: AppColors.primary)),
              const SizedBox(height: 5),
              const Text('Track reservations and customer feedback.',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: _filter('Branch', DropdownButtonFormField<String>(
                  key: ValueKey(selectedId),
                  initialValue: selectedId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: branches.map((b) => DropdownMenuItem(
                    value: b.id,
                    child: Text('${b.cafeName} - ${b.branchName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11)),
                  )).toList(),
                  onChanged: (value) => setState(() => _selectedBranchId = value),
                ))),
                const SizedBox(width: 10),
                Expanded(child: _filter('Period', DropdownButtonFormField<String>(
                  key: ValueKey(_period),
                  initialValue: _period,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'week', child: Text('This week')),
                    DropdownMenuItem(value: 'month', child: Text('This month')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _period = value);
                  },
                ))),
              ]),
              const SizedBox(height: 26),
              _heading('Reservation overview'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _metric('Total bookings', Icons.calendar_month_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _metric('Upcoming', Icons.schedule_outlined)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _metric('Completed', Icons.event_available_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _metric('Cancelled', Icons.event_busy_outlined)),
              ]),
              const SizedBox(height: 8),
              const Text('Booking statistics will appear once the booking module is connected.',
                  style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
              const SizedBox(height: 26),
              _heading('Daily table reservations'),
              const SizedBox(height: 12),
              _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                      style: const TextStyle(fontSize: 12)),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  const Expanded(child: Text('Selected time slot',
                      style: TextStyle(fontSize: 12, color: AppColors.secondaryText))),
                  DropdownButton<String>(
                    value: _timeSlot,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: '12:00', child: Text('12:00 PM')),
                      DropdownMenuItem(value: '15:00', child: Text('3:00 PM')),
                      DropdownMenuItem(value: '18:00', child: Text('6:00 PM')),
                      DropdownMenuItem(value: '20:00', child: Text('8:00 PM')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _timeSlot = value);
                    },
                  ),
                ]),
                const SizedBox(height: 12),
                const Text('Reserved tables: — / —',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                        color: AppColors.primary)),
                const SizedBox(height: 5),
                const Text('Awaiting table inventory and booking time-slot data.',
                    style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                const SizedBox(height: 10),
                Text('Branch seating capacity: ${selectedBranch.seatingCapacity} seats (not tables)',
                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
              ])),
              const SizedBox(height: 26),
              _heading('Reservation trends'),
              const SizedBox(height: 12),
              _panel(Text('No chart yet — requires actual booking dates for ${_period == 'week' ? 'this week' : 'this month'}.',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText))),
              const SizedBox(height: 26),
              _heading('Booking insights'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _metric('Busiest day', Icons.today_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _metric('Peak booking hour', Icons.access_time)),
              ]),
              const SizedBox(height: 12),
              _panel(const Row(children: [
                Expanded(child: Text('Cancellation rate',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                        color: AppColors.primary))),
                Text('—', style: TextStyle(fontSize: 20, color: AppColors.primary)),
              ])),
              const SizedBox(height: 26),
              _heading('Customer satisfaction'),
              const SizedBox(height: 12),
              StreamBuilder<List<CafeReview>>(
                key: ValueKey('reviews-$selectedId'),
                stream: _reviews.watchReviews(selectedId),
                builder: (context, reviewsSnapshot) {
                  if (reviewsSnapshot.hasError) {
                    return _panel(const Text('Unable to load reviews. Check Firestore permissions.'));
                  }
                  if (!reviewsSnapshot.hasData) {
                    return _panel(const Center(child: CircularProgressIndicator()));
                  }
                  final reviews = reviewsSnapshot.data!;
                  final summary = ReviewService.calculateSummary(reviews);
                  final count = summary['count'] as int;
                  if (count == 0) {
                    return _panel(const Text('No customer reviews for this branch yet.'));
                  }
                  final coffee = (summary['coffeeQuality'] as num).toDouble();
                  final wifi = (summary['wifiReliability'] as num).toDouble();
                  final study = (summary['studyVibe'] as num).toDouble();
                  final value = (summary['valueForMoney'] as num).toDouble();
                  final overall = (coffee + wifi + study + value) / 4;
                  return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Average rating', style: TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600, color: AppColors.primary)),
                        const SizedBox(height: 4),
                        Text('Based on $count real customer reviews (all time)',
                            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                      ])),
                      const Icon(Icons.star_rounded, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Text('${overall.toStringAsFixed(1)} / 5', style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ]),
                    const SizedBox(height: 20),
                    _ratingBar('Coffee quality', coffee),
                    _ratingBar('Wi-Fi reliability', wifi),
                    _ratingBar('Study vibe', study),
                    _ratingBar('Value for money', value),
                  ]));
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _message(String text) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, textAlign: TextAlign.center),
  ));

  Widget _filter(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
      const SizedBox(height: 6),
      field,
    ],
  );

  Widget _heading(String title) => Text(title, style: const TextStyle(
    fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.primary,
  ));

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

  Widget _metric(String label, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.background,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: AppColors.lightAccent,
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 21, color: AppColors.primary),
      ),
      const SizedBox(height: 12),
      const Text('—', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w600,
          color: AppColors.primary)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
    ]),
  );

  Widget _ratingBar(String label, double value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(
            fontSize: 12, color: AppColors.primaryText))),
        Text('${value.toStringAsFixed(1)}/5', style: const TextStyle(
            fontSize: 11, color: AppColors.secondaryText)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(7),
        child: LinearProgressIndicator(
          minHeight: 7,
          value: value / 5,
          backgroundColor: AppColors.lightAccent,
          color: AppColors.secondary,
        ),
      ),
    ]),
  );
}
