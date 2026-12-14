import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/profile_options.dart';
import 'package:itcs444_coffee_app/auth_profiles/screens/branch_form_screen.dart';
import 'package:itcs444_coffee_app/auth_profiles/screens/edit_profile_screen.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/profile_service.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/form_widgets.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/photo_widgets.dart';

import '../../image_helper.dart';
import '../../themes/app_colors.dart';

// The "Profile" tab for both roles.
// Customers see their preferences and favorite drinks; owners also manage their café branches.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _header(context, user),
        const SizedBox(height: 24),
        SectionCard(
          title: 'Contact',
          children: [
            InfoRow(icon: Icons.mail_outline, label: 'Email', value: user.email),
            InfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: user.phone.isEmpty ? 'Not set' : user.phone,
            ),
          ],
        ),
        if (user.isOwner)
          _OwnerBranches(ownerId: user.id)
        else ...[
          SectionCard(
            title: 'Coffee preferences',
            children: [
              InfoRow(
                icon: Icons.local_fire_department_outlined,
                label: 'Roast',
                value: ProfileOptions.label(ProfileOptions.roasts, user.preferredRoast),
              ),
              InfoRow(
                icon: Icons.coffee_maker_outlined,
                label: 'Brew style',
                value: ProfileOptions.label(ProfileOptions.brewStyles, user.preferredBrewStyle),
              ),
            ],
          ),
          SectionCard(
            title: 'Favorite drinks',
            children: [
              PhotoStrip(
                photos: user.favoriteDrinkPhotos,
                emptyText: 'Add photos of your favorite drinks from Edit profile.',
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _header(BuildContext context, AppUser user) {
    return Column(
      children: [
        ProfileAvatar(photo: user.profilePhotoUrl, name: user.name),
        const SizedBox(height: 12),
        Text(
          user.name.isEmpty ? 'Your name' : user.name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.lightAccent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            user.isOwner ? 'Café Owner / Barista' : 'Coffee Explorer',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.secondary),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Edit profile'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
          ),
        ),
      ],
    );
  }
}

class _OwnerBranches extends StatefulWidget {
  final String ownerId;
  const _OwnerBranches({required this.ownerId});

  @override
  State<_OwnerBranches> createState() => _OwnerBranchesState();
}

class _OwnerBranchesState extends State<_OwnerBranches> {
  late final Stream<List<Branch>> _stream = ProfileService().watchOwnerBranches(widget.ownerId);

  void _open([Branch? branch]) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BranchFormScreen(ownerId: widget.ownerId, branch: branch),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'My café branches',
      subtitle: 'Specs, amenities, prices and photos customers see.',
      trailing: TextButton.icon(
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add'),
        onPressed: _open,
      ),
      children: [
        StreamBuilder<List<Branch>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) return const Text('Could not load your branches.');
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final branches = snap.data!;
            if (branches.isEmpty) {
              return SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Set up your first branch'),
                  onPressed: _open,
                ),
              );
            }
            return Column(
              children: [
                for (final b in branches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _branchTile(b),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _branchTile(Branch b) {
    final done = b.completion;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(b),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.lightAccent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 52,
                height: 52,
                child: b.photoUrls.isNotEmpty
                    ? ImageHelper.show(b.photoUrls.first, width: 52, height: 52)
                    : const ColoredBox(
                        color: AppColors.background,
                        child: Icon(Icons.storefront_outlined, color: AppColors.secondary),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.cafeName.isEmpty ? 'Unnamed café' : b.cafeName,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                  Text(
                    [b.branchName, b.area].where((s) => s.isNotEmpty).toSet().join(' · '),
                    style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: done / 100,
                            minHeight: 5,
                            backgroundColor: AppColors.border,
                            color: done == 100 ? Colors.green.shade600 : AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        done == 100 ? 'Complete' : '$done%',
                        style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                Icon(
                  b.isActive ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18,
                  color: b.isActive ? AppColors.primary : AppColors.secondaryText,
                ),
                Text(
                  b.isActive ? 'Live' : 'Hidden',
                  style: const TextStyle(fontSize: 10, color: AppColors.secondaryText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
