
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../themes/app_colors.dart';
import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../services/review_service.dart';
import 'cafe_reviews_screen.dart';
//manage services
import '../../services_passes/screens/manage_cafe_services_screen.dart';

class OwnerDashboard extends StatelessWidget {
  final VoidCallback onBookings;
  final VoidCallback onAnalytics;

  const OwnerDashboard({
    super.key,
    required this.onBookings,
    required this.onAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final name = user?.name.trim() ?? '';

    if (user == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Personalised greeting
          Text(
            name.isEmpty
                ? 'Hello!'
                : 'Hello, ${name[0].toUpperCase()}${name.substring(1)}',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.secondaryText,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Your business at a glance.',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Manage and monitor your café\'s performance.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),

          const SizedBox(height: 24),

          // Retrieve branches belonging to this owner
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('branches')
                .where('ownerId', isEqualTo: user.id)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Unable to load your branches.'),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final docs = snapshot.data!.docs;

              final branches = docs
                  .map((doc) =>
                      Branch.fromMap(doc.id, doc.data()))
                  .toList();

              final activeBranches = docs
                  .where((doc) =>
                      doc.data()['isActive'] == true)
                  .length;

              final totalSeating = branches.fold<int>(
                0,
                (total, branch) =>
                    total + branch.seatingCapacity,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary card
                  _summaryCard(branches.length),

                  const SizedBox(height: 16),

                  // Statistics - first row
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          'Active branches',
                          '$activeBranches',
                          Icons.storefront_outlined,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: _statCard(
                          'Total seating',
                          '$totalSeating',
                          Icons.event_seat_outlined,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Statistics - second row
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          'Reservations',
                          '—',
                          Icons.calendar_month_outlined,
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Retrieve average customer rating
                      Expanded(
                        child: FutureBuilder<double?>(
                          future: ReviewService()
                              .getOwnerAverageRating(
                            branches
                                .map((branch) => branch.id)
                                .toList(),
                          ),
                          builder: (context, snapshot) {
                            String rating = '—';

                            if (snapshot.hasError) {
                              rating = 'N/A';
                            } else if (
                              snapshot.connectionState ==
                                  ConnectionState.waiting
                            ) {
                              rating = '...';
                            } else if (snapshot.data != null) {
                              rating =
                                  '${snapshot.data!.toStringAsFixed(1)}/5';
                            }

                            return _statCard(
                              'Average rating',
                              rating,
                              Icons.star_outline_rounded,
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // Quick actions
                  _sectionTitle('Quick actions'),

                  const SizedBox(height: 14),

                  _actionCard(
                    icon: Icons.calendar_month_outlined,
                    title: 'Manage reservations',
                    subtitle: 'View your customer bookings',
                    onTap: onBookings,
                  ),

                  const SizedBox(height: 10),

                  _actionCard(
                    icon: Icons.bar_chart_rounded,
                    title: 'Business analytics',
                    subtitle: 'Track your café\'s performance',
                    onTap: onAnalytics,
                  ),
                  
const SizedBox(height: 10),


const SizedBox(height: 10),

_actionCard(
  icon: Icons.settings_outlined,
  title: 'Manage cafe services',
  subtitle: 'Add or update prices and amenities',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const ManageCafeServicesScreen(),
      ),
    );
  },
),



                  const SizedBox(height: 28),

                  // Owner's branches
                  _sectionTitle('Your branches'),

                  const SizedBox(height: 14),

                  if (branches.isEmpty)
                    _emptyBranches()
                  else
                    ...List.generate(
                      branches.length,
                      (index) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CafeReviewsScreen(
                                  branch: branches[index],
                                ),
                              ),
                            );
                          },
                          child: _branchCard(
                            branches[index],
                            docs[index].data()['isActive'] ==
                                true,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // SECTION TITLE

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
    );
  }

  // GRADIENT SUMMARY CARD

  Widget _summaryCard(int branchCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFF142D35),
            AppColors.primary,
            AppColors.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Your café branches',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),

              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            '$branchCount',
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Across all locations',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFFD9E6E9),
            ),
          ),
        ],
      ),
    );
  }

  // REUSABLE STATISTICS CARD

  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 21,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  // QUICK ACTION CARD

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(
          color: AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.lightAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // BRANCH CARD

  Widget _branchCard(Branch branch, bool isActive) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branch.cafeName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  branch.branchName.isEmpty
                      ? branch.area
                      : branch.branchName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isActive ? 'Active' : 'Inactive',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive
                    ? AppColors.primary
                    : AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // EMPTY BRANCH STATE

  Widget _emptyBranches() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 32,
            color: AppColors.secondary,
          ),

          SizedBox(height: 12),

          Text(
            'No café branches yet',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Your café branches will appear here once added.',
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
}
