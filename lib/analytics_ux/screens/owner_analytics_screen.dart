import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../booking_calendar/models/booking_model.dart';
import '../../booking_calendar/services/booking_service.dart';
import '../../themes/app_colors.dart';
import '../models/cafe_review.dart';
import '../services/review_service.dart';

/// Presentation-only redesign of the live Cafévia owner analytics page.
/// Retains the booking team's BookingService and the review team's ReviewService.
/// Does not create, update, or delete bookings.
class OwnerAnalyticsScreen extends StatefulWidget {
  const OwnerAnalyticsScreen({super.key});

  @override
  State<OwnerAnalyticsScreen> createState() => _OwnerAnalyticsScreenState();
}

class _OwnerAnalyticsScreenState extends State<OwnerAnalyticsScreen> {
  final ReviewService _reviews = ReviewService();
  final BookingService _bookings = BookingService();
  String? _branchId;
  String _period = 'all';
  DateTime _day = DateTime.now();
  String _slot = 'all';

  DateTime _date(DateTime date) => DateTime(date.year, date.month, date.day);

  DateTime _weekStart(DateTime date) =>
      _date(date).subtract(Duration(days: date.weekday - 1));

  bool _inPeriod(Booking booking) {
    final date = _date(booking.day);
    final today = _date(DateTime.now());
    if (_period == 'week') {
      final start = _weekStart(today);
      return !date.isBefore(start) &&
          date.isBefore(start.add(const Duration(days: 7)));
    }
    if (_period == 'month') {
      return date.year == today.year && date.month == today.month;
    }
    return true;
  }

  Future<void> _chooseDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (!mounted || date == null) return;
    setState(() {
      _day = date;
      _slot = 'all';
    });
  }

  Future<void> _replyToReview(String branchId, CafeReview review) async {
    final controller = TextEditingController(text: review.ownerReply);
    final reply = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(review.ownerReply.isEmpty
            ? 'Reply to review'
            : 'Edit café response'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          maxLength: 600,
          decoration: const InputDecoration(
            labelText: 'Public response',
            hintText: 'Thank the customer or respond to their feedback.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          if (review.ownerReply.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, ''),
              child: const Text('Remove reply'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || reply == null) return;
    try {
      await _reviews.replyToReview(branchId, review.customerId, reply);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Café response updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save reply: $error')),
      );
    }
  }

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
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load branches. Check Firebase permissions.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final branches = snapshot.data!.docs
            .map((doc) => Branch.fromMap(doc.id, doc.data()))
            .toList();
        if (branches.isEmpty) {
          return const Center(child: Text('Create a café branch to see analytics.'));
        }
        final branch = branches.firstWhere(
          (item) => item.id == _branchId,
          orElse: () => branches.first,
        );

        return LayoutBuilder(
          builder: (context, viewport) {
            final compact = viewport.maxWidth < 650;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 16 : 26,
                vertical: compact ? 20 : 28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _pageHeading(),
                      const SizedBox(height: 22),
                      _filters(branches, branch, compact),
                      const SizedBox(height: 32),
                      _sectionHeading(
                        'Reservations',
                        'Booking performance and daily activity',
                        Icons.calendar_month_outlined,
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<List<Booking>>(
                        stream: _bookings.ownerBookings(owner.id),
                        builder: (context, bookingSnapshot) {
                          if (bookingSnapshot.hasError) {
                            return _surface(
                              const Text('Bookings could not be loaded. Check Firestore permissions.'),
                            );
                          }
                          if (!bookingSnapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final forBranch = bookingSnapshot.data!
                              .where((booking) => booking.branchId == branch.id)
                              .toList();
                          final filtered = forBranch.where(_inPeriod).toList();
                          return _bookingAnalytics(filtered, forBranch, branch);
                        },
                      ),
                      const SizedBox(height: 32),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: 30),
                      _sectionHeading(
                        'Customer satisfaction',
                        'Ratings, trends and feedback from real customer reviews',
                        Icons.star_outline_rounded,
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<List<CafeReview>>(
                        key: ValueKey('reviews-${branch.id}'),
                        stream: _reviews.watchReviews(branch.id),
                        builder: (context, reviewSnapshot) {
                          if (reviewSnapshot.hasError) {
                            return _surface(
                              const Text('Unable to load customer reviews. Check Firestore rules.'),
                            );
                          }
                          if (!reviewSnapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          return _reviewAnalytics(branch.id, reviewSnapshot.data!);
                        },
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _pageHeading() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Business performance',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'A clear view of your reservations and customer experience.',
            style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF3F9878),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'Live Firebase data',
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              ),
            ],
          ),
        ],
      );

  Widget _filters(List<Branch> branches, Branch branch, bool compact) {
    final branchField = DropdownButtonFormField<String>(
      key: ValueKey('branch-${branch.id}'),
      initialValue: branch.id,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Café branch'),
      items: branches
          .map((item) => DropdownMenuItem<String>(
                value: item.id,
                child: Text(
                  '${item.cafeName} — ${item.branchName}',
                  overflow: TextOverflow.ellipsis,
                ),
              ))
          .toList(),
      onChanged: (id) => setState(() {
        _branchId = id;
        _slot = 'all';
      }),
    );
    final periodField = DropdownButtonFormField<String>(
      key: ValueKey('period-$_period'),
      initialValue: _period,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Reservation date range'),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All reservation dates')),
        DropdownMenuItem(value: 'week', child: Text('This week')),
        DropdownMenuItem(value: 'month', child: Text('This month')),
      ],
      onChanged: (value) {
        if (value != null) setState(() => _period = value);
      },
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: compact
          ? Column(children: [
              branchField,
              const SizedBox(height: 12),
              periodField,
            ])
          : Row(children: [
              Expanded(flex: 3, child: branchField),
              const SizedBox(width: 14),
              Expanded(flex: 2, child: periodField),
            ]),
    );
  }

  Widget _bookingAnalytics(
    List<Booking> entries,
    List<Booking> allForBranch,
    Branch branch,
  ) {
    final now = DateTime.now();
    final confirmed = entries.where((b) => b.status == Booking.confirmed).toList();
    final upcoming = confirmed.where((b) => b.startsAt.isAfter(now)).length;
    final awaiting = confirmed.where((b) => !b.startsAt.isAfter(now)).length;
    final completed = entries.where((b) => b.status == Booking.completed).length;
    final cancelled = entries.where((b) => b.status == Booking.cancelled).length;
    final noShows = entries.where((b) => b.status == Booking.noShow).length;
    final cancellationRate = entries.isEmpty ? 0.0 : cancelled * 100 / entries.length;
    final active = entries.where((b) =>
        b.status != Booking.cancelled && b.status != Booking.noShow).toList();
    final guests = active.fold<int>(0, (sum, b) => sum + b.guests);

    final weekdayCounts = <String, int>{};
    final timeCounts = <String, int>{};
    for (final booking in active) {
      final weekday = DateFormat('EEEE').format(booking.day);
      weekdayCounts[weekday] = (weekdayCounts[weekday] ?? 0) + 1;
      timeCounts[booking.time] = (timeCounts[booking.time] ?? 0) + 1;
    }
    final busiestDay = _topKey(weekdayCounts);
    final popularTime = _topKey(timeCounts);

    final onDate = allForBranch.where((b) => b.isOn(_day)).toList();
    final slots = onDate.map((b) => b.time).where((s) => s.isNotEmpty).toSet().toList()
      ..sort((a, b) => timeToMinutes(a).compareTo(timeToMinutes(b)));
    final selectedSlot = slots.contains(_slot) ? _slot : 'all';
    final daily = onDate
        .where((b) => selectedSlot == 'all' || b.time == selectedSlot)
        .toList();
    final dailyActive = daily.where((b) =>
        b.status != Booking.cancelled && b.status != Booking.noShow).toList();
    final dailyGuests = dailyActive.fold<int>(0, (sum, b) => sum + b.guests);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _metricGrid([
          _metric('Total bookings', '${entries.length}', Icons.calendar_today_outlined,
              featured: true),
          _metric('Upcoming', '$upcoming', Icons.schedule_outlined),
          _metric('Completed', '$completed', Icons.event_available_outlined),
          _metric('Cancelled', '$cancelled', Icons.event_busy_outlined),
          _metric('No-shows', '$noShows', Icons.person_off_outlined),
          _metric('Past / pending', '$awaiting', Icons.pending_actions_outlined),
        ]),
        const SizedBox(height: 14),
        _responsivePair(
          _surface(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _panelTitle('Reservation trend', 'Bookings over time'),
                const SizedBox(height: 20),
                _trendChart(allForBranch),
              ],
            ),
          ),
          _surface(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _panelTitle('Booking insights', 'Based on the selected period'),
                const SizedBox(height: 18),
                _insightRow('Cancellation rate', '${cancellationRate.toStringAsFixed(1)}%'),
                const Divider(height: 22, color: AppColors.border),
                _insightRow('Guests in active bookings', '$guests'),
                const Divider(height: 22, color: AppColors.border),
                _insightRow('Busiest day', busiestDay),
                const Divider(height: 22, color: AppColors.border),
                _insightRow('Most popular time', popularTime),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _surface(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _panelTitle('Daily reservation activity', 'Choose a date and reservation time'),
              const SizedBox(height: 14),
              LayoutBuilder(builder: (context, size) {
                final dateButton = OutlinedButton.icon(
                  onPressed: _chooseDay,
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(DateFormat('EEE, dd MMM yyyy').format(_day)),
                );
                final timeField = DropdownButtonFormField<String>(
                  key: ValueKey('slot-${branch.id}-${DateFormat('yyyyMMdd').format(_day)}-$selectedSlot'),
                  initialValue: selectedSlot,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Reservation time'),
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('All times')),
                    ...slots.map((slot) => DropdownMenuItem(value: slot, child: Text(slot))),
                  ],
                  onChanged: (value) => setState(() => _slot = value ?? 'all'),
                );
                if (size.maxWidth < 520) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [dateButton, const SizedBox(height: 12), timeField],
                  );
                }
                return Row(children: [
                  dateButton,
                  const SizedBox(width: 14),
                  Expanded(child: timeField),
                ]);
              }),
              const SizedBox(height: 20),
              _simpleStats([
                MapEntry('Reservations', '${dailyActive.length}'),
                MapEntry('Booked guests', '$dailyGuests'),
                MapEntry('Branch seating capacity', '${branch.seatingCapacity} seats'),
              ]),
              const SizedBox(height: 14),
              const Text(
                'Reservations exclude cancelled and no-show bookings. Seating capacity is not a count of available tables.',
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              ),
              if (awaiting > 0) ...[
                const SizedBox(height: 8),
                const Text(
                  'Past / pending bookings still need the owner to mark them completed or no-show.',
                  style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _topKey(Map<String, int> values) {
    if (values.isEmpty) return '—';
    final sorted = values.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  Widget _trendChart(List<Booking> all) {
    final today = _date(DateTime.now());
    final values = <MapEntry<String, int>>[];
    if (_period == 'week') {
      final start = _weekStart(today);
      for (var i = 0; i < 7; i++) {
        final day = start.add(Duration(days: i));
        values.add(MapEntry(DateFormat('E').format(day),
            all.where((booking) => booking.isOn(day)).length));
      }
    } else if (_period == 'month') {
      for (var w = 0; w < 5; w++) {
        values.add(MapEntry('W${w + 1}', all.where((booking) =>
            booking.day.year == today.year &&
            booking.day.month == today.month &&
            (booking.day.day - 1) ~/ 7 == w).length));
      }
    } else {
      for (var i = 5; i >= 0; i--) {
        final month = DateTime(today.year, today.month - i, 1);
        values.add(MapEntry(DateFormat('MMM').format(month),
            all.where((booking) => booking.day.year == month.year &&
                booking.day.month == month.month).length));
      }
    }
    return _barChart(values, height: 154);
  }

  Widget _reviewAnalytics(String branchId, List<CafeReview> reviews) {
    if (reviews.isEmpty) {
      return _surface(const Text('No customer reviews yet for this branch.'));
    }
    final summary = ReviewService.calculateSummary(reviews);
    final average = reviews.fold<double>(0, (sum, r) => sum + r.overallRating) /
        reviews.length;
    final responded = reviews.where((r) => r.ownerReply.trim().isNotEmpty).length;
    final positive = reviews.where((r) => r.overallRating >= 4).length;
    final lowRated = reviews.where((r) => r.overallRating <= 2).length;
    final stars = List<int>.filled(5, 0);
    for (final review in reviews) {
      final rating = review.overallRating.round().clamp(1, 5).toInt();
      stars[rating - 1]++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _metricGrid([
          _metric('Average rating', '${average.toStringAsFixed(1)} / 5', Icons.star_rounded,
              featured: true),
          _metric('Customer reviews', '${reviews.length}', Icons.rate_review_outlined),
          _metric('Owner responses', '$responded / ${reviews.length}', Icons.forum_outlined),
          _metric('Low-rated reviews', '$lowRated', Icons.flag_outlined),
        ], maxColumns: 4),
        const SizedBox(height: 14),
        _responsivePair(
          _surface(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _panelTitle('Category ratings', 'Average score by category'),
              const SizedBox(height: 20),
              _rating('Coffee quality', (summary['coffeeQuality'] as num).toDouble()),
              _rating('Wi-Fi reliability', (summary['wifiReliability'] as num).toDouble()),
              _rating('Study vibe', (summary['studyVibe'] as num).toDouble()),
              _rating('Value for money', (summary['valueForMoney'] as num).toDouble()),
            ],
          )),
          _surface(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _panelTitle('Rating distribution', '$positive positive reviews (4–5 stars)'),
              const SizedBox(height: 20),
              ...List.generate(5, (index) {
                final star = 5 - index;
                return _ratingDistribution(star, stars[star - 1], reviews.length);
              }),
            ],
          )),
        ),
        const SizedBox(height: 14),
        _surface(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _panelTitle('Review activity', 'New reviews over the last six months'),
            const SizedBox(height: 18),
            _reviewActivity(reviews),
          ],
        )),
        const SizedBox(height: 30),
        _sectionHeading(
          'Customer feedback',
          'Your 10 most recent reviews — reply publicly as the café owner',
          Icons.chat_bubble_outline_rounded,
        ),
        const SizedBox(height: 14),
        ...reviews.take(10).map((review) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _reviewCard(branchId, review),
            )),
      ],
    );
  }

  Widget _reviewCard(String branchId, CafeReview review) {
    final name = review.customerName.trim().isEmpty
        ? 'Customer'
        : review.customerName.trim();
    return _surface(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.lightAccent,
              child: Text(
                name.substring(0, 1).toUpperCase(),
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.primary)),
                const SizedBox(height: 2),
                Text(DateFormat('dd MMM yyyy • h:mm a').format(review.createdAt.toLocal()),
                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
              ],
            )),
            const Icon(Icons.star_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(review.overallRating.toStringAsFixed(1),
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: 13),
        Text(review.comment.trim().isEmpty ? 'No written comment.' : review.comment,
            style: const TextStyle(fontSize: 13, color: AppColors.primaryText)),
        if (review.ownerReply.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your reply', style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(height: 4),
              Text(review.ownerReply),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () => _replyToReview(branchId, review),
            icon: const Icon(Icons.reply_outlined, size: 16),
            label: Text(review.ownerReply.isEmpty ? 'Reply' : 'Edit reply'),
          ),
        ),
      ],
    ));
  }

  Widget _reviewActivity(List<CafeReview> reviews) {
    final today = DateTime.now();
    final points = <MapEntry<String, int>>[];
    for (var i = 5; i >= 0; i--) {
      final month = DateTime(today.year, today.month - i, 1);
      points.add(MapEntry(
        DateFormat('MMM').format(month),
        reviews.where((review) => review.createdAt.year == month.year &&
            review.createdAt.month == month.month).length,
      ));
    }
    return _barChart(points, height: 132);
  }

  Widget _barChart(List<MapEntry<String, int>> values, {required double height}) {
    final maximum = values.fold<int>(0, (previous, item) =>
        item.value > previous ? item.value : previous);
    final chartHeight = height - 48;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values.map((item) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('${item.value}', style: const TextStyle(
                    fontSize: 10, color: AppColors.secondaryText)),
                const SizedBox(height: 5),
                Container(
                  width: 38,
                  height: maximum == 0 ? 4.0 : chartHeight * item.value / maximum,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
                const SizedBox(height: 7),
                Text(item.key, style: const TextStyle(
                    fontSize: 10, color: AppColors.secondaryText)),
              ],
            ),
          ),
        )).toList(),
      ),
    );
  }

  Widget _rating(String label, double score) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
        Text('${score.toStringAsFixed(1)} / 5', style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
      ]),
      const SizedBox(height: 8),
      LinearProgressIndicator(
        minHeight: 7,
        value: (score / 5).clamp(0.0, 1.0).toDouble(),
        backgroundColor: AppColors.lightAccent,
        color: AppColors.secondary,
      ),
    ]),
  );

  Widget _ratingDistribution(int stars, int count, int total) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(children: [
      SizedBox(width: 56, child: Text('$stars stars', style: const TextStyle(fontSize: 11))),
      Expanded(child: LinearProgressIndicator(
        minHeight: 8,
        value: total == 0 ? 0.0 : count / total,
        backgroundColor: AppColors.lightAccent,
        color: AppColors.secondary,
      )),
      const SizedBox(width: 12),
      SizedBox(width: 28, child: Text('$count', textAlign: TextAlign.right)),
    ]),
  );

  Widget _pageCardTitle(String title) => Text(title,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14,
          color: AppColors.primary));

  Widget _panelTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _pageCardTitle(title),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(
          fontSize: 11, color: AppColors.secondaryText)),
    ],
  );

  Widget _sectionHeading(String title, String subtitle, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.lightAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18,
              fontWeight: FontWeight.w700, color: AppColors.primary)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(
              fontSize: 12, color: AppColors.secondaryText)),
        ],
      )),
    ],
  );

  Widget _surface(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );

  Widget _metric(String label, String value, IconData icon, {bool featured = false}) {
    return Container(
      height: 112,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: featured ? AppColors.lightAccent : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: featured ? AppColors.lightAccent : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 17, color: AppColors.secondary),
            const Spacer(),
          ]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(
              fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.primary)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
        ],
      ),
    );
  }

  Widget _metricGrid(List<Widget> cards, {int maxColumns = 3}) =>
      LayoutBuilder(builder: (context, size) {
        final columns = size.maxWidth >= 840
            ? maxColumns
            : size.maxWidth >= 470
                ? 2
                : 1;
        const gap = 12.0;
        final width = (size.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards.map((card) => SizedBox(width: width, child: card)).toList(),
        );
      });

  Widget _responsivePair(Widget left, Widget right) => LayoutBuilder(
    builder: (context, size) {
      if (size.maxWidth < 770) {
        return Column(children: [left, const SizedBox(height: 14), right]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 14),
          Expanded(child: right),
        ],
      );
    },
  );

  Widget _insightRow(String label, String value) => Row(children: [
    Expanded(child: Text(label,
        style: const TextStyle(fontSize: 12, color: AppColors.secondaryText))),
    const SizedBox(width: 12),
    Flexible(child: Text(value,
        textAlign: TextAlign.right,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
            color: AppColors.primary))),
  ]);

  Widget _simpleStats(List<MapEntry<String, String>> stats) => LayoutBuilder(
    builder: (context, size) {
      final columns = size.maxWidth >= 640 ? 3 : size.maxWidth >= 390 ? 2 : 1;
      const gap = 10.0;
      final width = (size.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: stats.map((stat) => SizedBox(
          width: width,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(stat.value, style: const TextStyle(fontSize: 19,
                  fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 3),
              Text(stat.key, style: const TextStyle(fontSize: 11,
                  color: AppColors.secondaryText)),
            ]),
          ),
        )).toList(),
      );
    },
  );
}
