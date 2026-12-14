import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../themes/app_colors.dart';
import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../image_helper.dart';
import 'cafe_reviews_screen.dart';
import '../widgets/cafe_rating.dart';

class CustomerDashboard extends StatefulWidget {
  final VoidCallback onExplore;

  const CustomerDashboard({super.key, required this.onExplore});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _selectedCategory = 0;

  final _branchesStream = FirebaseFirestore.instance
      .collection('branches')
      .where('isActive', isEqualTo: true)
      .snapshots();

  List<Branch> _filterBranches(List<Branch> branches) {
    switch (_selectedCategory) {
      case 1:
        return branches.where((b) => b.studyFriendly).toList();
      case 2:
        return branches.where((b) => b.openLate).toList();
      case 3:
        return branches.where((b) => b.outdoorSeating).toList();
      default:
        return branches;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final name = user?.name.trim() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting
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
            'Find your next spot.',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 24),

          // Explore shortcut
          Material(
            color: AppColors.lightAccent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.onExplore,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: AppColors.secondaryText,
                      size: 22,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Explore cafés',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Categories
          _sectionTitle('Find your vibe'),

          const SizedBox(height: 16),

          Row(
            children: [
              _category(0, Icons.coffee_rounded, 'All'),
              _category(1, Icons.menu_book_rounded, 'Study'),
              _category(2, Icons.nightlight_outlined, 'Open late'),
              _category(3, Icons.park_outlined, 'Outdoor'),
            ],
          ),

          const SizedBox(height: 28),

          // Café section heading
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionTitle('Discover cafés'),
              TextButton(
                onPressed: widget.onExplore,
                child: const Text('See all'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Retrieve cafés from Firestore
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _branchesStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _messageCard(
                  Icons.error_outline,
                  'Unable to load cafés',
                  'Please try again later.',
                );
              }

              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final branches = snapshot.data!.docs
                  .map((doc) => Branch.fromMap(doc.id, doc.data()))
                  .toList();

              final filtered = _filterBranches(branches);

              if (filtered.isEmpty) {
                return _messageCard(
                  Icons.coffee_outlined,
                  'No cafés found',
                  'Try exploring another category.',
                );
              }

              return SizedBox(
                height: 260,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final branch = filtered[index];

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CafeReviewsScreen(branch: branch),
                          ),
                        );
                      },
                      child: _cafeCard(branch),
                    );
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 28),

          // Reservations section
          _sectionTitle('Upcoming reservation'),

          const SizedBox(height: 16),

          _reservationCard(),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Reusable section title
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

  // Reusable category button
  Widget _category(int index, IconData icon, String label) {
    final isSelected = _selectedCategory == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCategory = index;
          });
        },
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.lightAccent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 26,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? AppColors.primary : AppColors.secondaryText,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable café card
  Widget _cafeCard(Branch branch) {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 125,
            color: AppColors.lightAccent,
            child: branch.photoUrls.isNotEmpty
                ? ImageHelper.show(
                    branch.photoUrls.first,
                    width: double.infinity,
                    height: 125,
                    fit: BoxFit.cover,
                  )
                : const Center(
                    child: Icon(
                      Icons.coffee_outlined,
                      color: AppColors.secondary,
                      size: 38,
                    ),
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branch.cafeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),

                CafeRating(branchId: branch.id),

                const SizedBox(height: 6),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        branch.area.isEmpty ? branch.branchName : branch.area,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(
                      Icons.wifi,
                      size: 15,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${branch.wifiTier.replaceAll('_', ' ')} Wi-Fi',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.secondary,
                      ),
                    ),
                    if (branch.outdoorSeating) ...[
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.park_outlined,
                        size: 15,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Outdoor',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Loading failure and empty-state message
  Widget _messageCard(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: AppColors.secondary),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  // Reservation section — awaiting booking integration
  Widget _reservationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.calendar_month_outlined,
            size: 30,
            color: AppColors.secondary,
          ),

          const SizedBox(height: 12),

          const Text(
            'Plan your next café visit',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Find a café you love and reserve your next visit.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),

          const SizedBox(height: 16),

          OutlinedButton(
            onPressed: widget.onExplore,
            child: const Text('Explore cafés'),
          ),
        ],
      ),
    );
  }
}
