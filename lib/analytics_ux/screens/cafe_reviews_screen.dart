
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../themes/app_colors.dart';
import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../image_helper.dart';

import '../models/cafe_review.dart';
import '../services/review_service.dart';

class CafeReviewsScreen extends StatefulWidget {
  final Branch branch;

  const CafeReviewsScreen({
    super.key,
    required this.branch,
  });

  @override
  State<CafeReviewsScreen> createState() =>
      _CafeReviewsScreenState();
}

class _CafeReviewsScreenState
    extends State<CafeReviewsScreen> {
  final _service = ReviewService();

  late final Stream<List<CafeReview>> _reviewsStream;

  @override
  void initState() {
    super.initState();

    _reviewsStream = _service.watchReviews(
      widget.branch.id,
    );
  }

  static const _attributes = [
    'Coffee quality',
    'Wi-Fi reliability',
    'Study vibe',
    'Value for money',
  ];

  static const _ratingKeys = [
    'coffeeQuality',
    'wifiReliability',
    'studyVibe',
    'valueForMoney',
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final branch = widget.branch;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reviews'),
      ),
      body: StreamBuilder<List<CafeReview>>(
        stream: _reviewsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            debugPrint(snapshot.error.toString());

            return const Center(
              child: Text('Unable to load reviews.'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final reviews = snapshot.data!;

          final summary =
              ReviewService.calculateSummary(reviews);

          CafeReview? myReview;

          for (final review in reviews) {
            if (review.customerId == user?.id) {
              myReview = review;
              break;
            }
          }

          final CafeReview? existingReview = myReview;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                // Café information
                _branchHeader(branch),

                const SizedBox(height: 24),

                // Overall and attribute ratings
                _ratingSummary(summary),

                const SizedBox(height: 24),

                // Only customers may write reviews
                if (user != null &&
                    user.role == 'customer')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _openReviewForm(existingReview);
                      },
                      icon: Icon(
                        existingReview == null
                            ? Icons.rate_review_outlined
                            : Icons.edit_outlined,
                        size: 19,
                      ),
                      label: Text(
                        existingReview == null
                            ? 'Write a review'
                            : 'Edit your review',
                      ),
                    ),
                  ),

                const SizedBox(height: 28),

                Text(
                  'Customer reviews (${reviews.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 14),

                if (reviews.isEmpty)
                  _emptyReviews()
                else
                  ...reviews.map(
                    (review) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: 14,
                      ),
                      child: _reviewCard(
                        review,
                        user?.id == review.customerId &&
                            user?.role == 'customer',
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // CAFÉ HEADER

  Widget _branchHeader(Branch branch) {
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.lightAccent,
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: branch.photoUrls.isNotEmpty
              ? ImageHelper.show(
                  branch.photoUrls.first,
                  fit: BoxFit.cover,
                )
              : const Icon(
                  Icons.coffee_outlined,
                  size: 32,
                  color: AppColors.primary,
                ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                branch.cafeName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                branch.area.isEmpty
                    ? branch.branchName
                    : branch.area,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // AVERAGE RATINGS

  Widget _ratingSummary(
    Map<String, dynamic> summary,
  ) {
    final count = summary['count'] as int;

    final overall = _ratingKeys.fold<double>(
          0,
          (sum, key) =>
              sum + (summary[key] as num).toDouble(),
        ) /
        4;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 38,
                color: AppColors.primary,
              ),

              const SizedBox(width: 10),

              Text(
                count == 0
                    ? '—'
                    : overall.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(width: 8),

              const Text(
                '/ 5',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),

          Text(
            count == 0
                ? 'Not rated yet'
                : 'Based on $count customer reviews',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),

          const SizedBox(height: 24),

          ...List.generate(4, (index) {
            final rating =
                (summary[_ratingKeys[index]] as num)
                    .toDouble();

            return Padding(
              padding: const EdgeInsets.only(
                bottom: 16,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _attributes[index],
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),

                      Text(
                        count == 0
                            ? '—'
                            : rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: rating / 5,
                      minHeight: 7,
                      backgroundColor:
                          AppColors.lightAccent,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // INDIVIDUAL REVIEW CARD

  Widget _reviewCard(
    CafeReview review,
    bool isMine,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor:
                    AppColors.lightAccent,
                child: Text(
                  review.customerName.isEmpty
                      ? '?'
                      : review.customerName[0]
                          .toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                     review.customerName.trim().isEmpty
                      ? 'Customer'
                      : review.customerName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),

                    Text(
                      DateFormat('dd MMM yyyy • h:mm a')
    .format(review.createdAt.toLocal()),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.star_rounded,
                color: AppColors.primary,
                size: 19,
              ),

              const SizedBox(width: 4),

              Text(
                review.overallRating
                    .toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),

              if (isMine)
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openReviewForm(review);
                    } else if (action == 'delete') {
                      _deleteReview(review);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit review'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete review'),
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _ratingBadge(
                'Coffee',
                review.coffeeQuality,
              ),
              _ratingBadge(
                'Wi-Fi',
                review.wifiReliability,
              ),
              _ratingBadge(
                'Study',
                review.studyVibe,
              ),
              _ratingBadge(
                'Value',
                review.valueForMoney,
              ),
            ],
          ),

          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 14),

            Text(
              review.comment,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: AppColors.primaryText,
              ),
            ),
          ],

          // Public response from the café owner, read from the same Firestore review.
          if (review.ownerReply.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Response from the café',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  if (review.ownerRepliedAt != null)
                    Text(
                      DateFormat('dd MMM yyyy • h:mm a')
                          .format(review.ownerRepliedAt!.toLocal()),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(review.ownerReply),
                ],
              ),
            ),
          ],

          if (review.photo.isNotEmpty) ...[
            const SizedBox(height: 14),

            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ImageHelper.show(
                review.photo,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingBadge(String label, int rating) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        '$label: $rating/5',
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.primary,
        ),
      ),
    );
  }

  // EMPTY STATE

  Widget _emptyReviews() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.rate_review_outlined,
            size: 32,
            color: AppColors.secondary,
          ),

          SizedBox(height: 12),

          Text(
            'No reviews yet',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Customer experiences will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  // OPEN REVIEW FORM

  Future<void> _openReviewForm(
    CafeReview? existing,
  ) async {
    final user = context.read<AuthController>().user;

    if (user == null || user.role != 'customer') {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewFormScreen(
          branch: widget.branch,
          customerId: user.id,
          customerName: user.name,
          existing: existing,
        ),
      ),
    );
  }

  // DELETE REVIEW

  Future<void> _deleteReview(
    CafeReview review,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your review?'),
        content: const Text(
          'This will remove your review and ratings.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),

          TextButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.deleteReview(
        widget.branch.id,
        review.customerId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review deleted.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete review.'),
        ),
      );
    }
  }
}

// WRITE OR EDIT REVIEW SCREEN

class ReviewFormScreen extends StatefulWidget {
  final Branch branch;
  final String customerId;
  final String customerName;
  final CafeReview? existing;

  const ReviewFormScreen({
    super.key,
    required this.branch,
    required this.customerId,
    required this.customerName,
    this.existing,
  });

  @override
  State<ReviewFormScreen> createState() =>
      _ReviewFormScreenState();
}

class _ReviewFormScreenState
    extends State<ReviewFormScreen> {
  final _service = ReviewService();

  late final TextEditingController _commentController;
  late List<int> _ratings;

  String _photo = '';
  bool _isSaving = false;

  static const _attributes = [
    'Coffee quality',
    'Wi-Fi reliability',
    'Study vibe',
    'Value for money',
  ];

  static const _descriptions = [
    'Taste and quality of the coffee.',
    'Speed and reliability of the connection.',
    'Comfort and atmosphere for studying.',
    'Quality in relation to the price.',
  ];

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;

    _commentController = TextEditingController(
      text: existing?.comment ?? '',
    );

    _ratings = [
      existing?.coffeeQuality ?? 0,
      existing?.wifiReliability ?? 0,
      existing?.studyVibe ?? 0,
      existing?.valueForMoney ?? 0,
    ];

    _photo = existing?.photo ?? '';
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await ImageHelper.pickAsBase64();

      if (photo == null || !mounted) return;

      if (photo.length > 500000) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please select a smaller photo.',
            ),
          ),
        );

        return;
      }

      setState(() {
        _photo = photo;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select photo.'),
        ),
      );
    }
  }

  Future<void> _submitReview() async {
    if (_ratings.any((rating) => rating == 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please rate all four categories.',
          ),
        ),
      );

      return;
    }

    setState(() {
      _isSaving = true;
    });

    final review = CafeReview(
      customerId: widget.customerId,
      customerName: widget.customerName,
      coffeeQuality: _ratings[0],
      wifiReliability: _ratings[1],
      studyVibe: _ratings[2],
      valueForMoney: _ratings[3],
      comment: _commentController.text.trim(),
      photo: _photo,
      createdAt: widget.existing?.createdAt ??
          DateTime.now(),
    );

    try {
      await _service.saveReview(
        widget.branch.id,
        review,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existing == null
                ? 'Review submitted successfully.'
                : 'Review updated successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      debugPrint(e.toString());

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save review.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allRated =
        _ratings.every((rating) => rating > 0);

    final overall =
        _ratings.reduce((a, b) => a + b) / 4;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? 'Write a review'
              : 'Edit review',
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                widget.branch.cafeName,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'How was your visit?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Share your experience with other '
                'café explorers.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.secondaryText,
                ),
              ),

              const SizedBox(height: 28),

              ...List.generate(
                4,
                (index) => _ratingRow(index),
              ),

              const SizedBox(height: 8),

              // LIVE OVERALL RATING
              AnimatedContainer(
                duration:
                    const Duration(milliseconds: 250),
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: allRated
                      ? AppColors.primary
                      : AppColors.lightAccent,
                  borderRadius:
                      BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Your overall rating',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: allRated
                              ? Colors.white
                              : AppColors.primary,
                        ),
                      ),
                    ),

                    Text(
                      allRated
                          ? '${overall.toStringAsFixed(1)}/5'
                          : '—',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: allRated
                            ? Colors.white
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Tell us about your experience',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: _commentController,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText:
                      'What did you like about this café?',
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Add a photo',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 10),

              if (_photo.isEmpty)
                Material(
                  color: AppColors.lightAccent,
                  borderRadius:
                      BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius:
                        BorderRadius.circular(14),
                    onTap: _isSaving ? null : _pickPhoto,
                    child: const SizedBox(
                      width: double.infinity,
                      height: 120,
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            color: AppColors.secondary,
                            size: 28,
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Upload a café or drink photo',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),

                          SizedBox(height: 4),

                          Text(
                            'Optional',
                            style: TextStyle(
                              fontSize: 10,
                              color:
                                  AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(14),
                      child: ImageHelper.show(
                        _photo,
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                      ),
                    ),

                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: IconButton(
                          tooltip: 'Remove photo',
                          icon: const Icon(Icons.close),
                          onPressed: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _photo = '';
                                  });
                                },
                        ),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : _submitReview,
                  child: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.existing == null
                              ? 'Submit review'
                              : 'Save changes',
                        ),
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ratingRow(int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _attributes[index],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),

              Text(
                '${_ratings[index]}/5',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          Text(
            _descriptions[index],
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: List.generate(5, (starIndex) {
              final selected =
                  starIndex < _ratings[index];

              return IconButton(
                tooltip: 'Rate ${starIndex + 1} out of 5',
                onPressed: _isSaving
                    ? null
                    : () {
                        setState(() {
                          _ratings[index] =
                              starIndex + 1;
                        });
                      },
                iconSize: 30,
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                icon: Icon(
                  selected
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: selected
                      ? AppColors.primary
                      : AppColors.secondaryText,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
