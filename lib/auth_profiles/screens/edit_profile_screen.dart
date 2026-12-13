import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/profile_options.dart';
import 'package:itcs444_coffee_app/auth_profiles/validators.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/form_widgets.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/photo_widgets.dart';

import '../../themes/app_colors.dart';

// Edit name, phone and photo (both roles), plus coffee preferences and
// favorite drink photos (customers only).
class EditProfileScreen extends StatefulWidget {
  final AppUser user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  late String _photo = widget.user.profilePhotoUrl;
  late String _roast = widget.user.preferredRoast;
  late String _brew = widget.user.preferredBrewStyle;
  late List<String> _drinks = widget.user.favoriteDrinkPhotos;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final photo = await pickPhoto(context);
    if (photo != null) setState(() => _photo = photo);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final updated = widget.user.copyWith(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      profilePhotoUrl: _photo,
      preferredRoast: _roast,
      preferredBrewStyle: _brew,
      favoriteDrinkPhotos: _drinks,
    );
    final problem = await context.read<AuthController>().updateProfile(updated);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(problem ?? 'Profile saved')),
    );
    if (problem == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isCustomer = !widget.user.isOwner;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Stack(
                children: [
                  ProfileAvatar(photo: _photo, name: _name.text, size: 104),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: AppColors.primary,
                      shape: const CircleBorder(),
                      child: IconButton(
                        icon: const Icon(Icons.camera_alt_outlined, size: 18, color: Colors.white),
                        tooltip: 'Change photo',
                        onPressed: _changePhoto,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_photo.isNotEmpty)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _photo = ''),
                  child: const Text('Remove photo', style: TextStyle(fontSize: 12)),
                ),
              ),
            const SizedBox(height: 20),

            SectionCard(
              title: 'Personal details',
              children: [
                const FieldLabel('Full name'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.name,
                  onChanged: (_) => setState(() {}), // keeps the avatar initial in sync
                  decoration: const InputDecoration(hintText: 'Your name'),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Phone (optional)'),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                  decoration: const InputDecoration(hintText: 'e.g. 3xxx xxxx'),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Email'),
                TextFormField(
                  initialValue: widget.user.email,
                  enabled: false,
                  decoration: const InputDecoration(helperText: 'Email is used to sign in and cannot be changed here.'),
                ),
              ],
            ),

            if (isCustomer) ...[
              SectionCard(
                title: 'Coffee preferences',
                subtitle: 'Helps us suggest cafés you will like.',
                children: [
                  const FieldLabel('Preferred roast'),
                  ChoiceChipRow(
                    options: ProfileOptions.roasts,
                    value: _roast,
                    onChanged: (v) => setState(() => _roast = v),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel('Preferred brew style'),
                  ChoiceChipRow(
                    options: ProfileOptions.brewStyles,
                    value: _brew,
                    onChanged: (v) => setState(() => _brew = v),
                  ),
                ],
              ),
              SectionCard(
                title: 'Favorite drinks',
                subtitle: 'Show off the drinks you love.',
                children: [
                  PhotoStrip(
                    photos: _drinks,
                    max: 6,
                    onChanged: (p) => setState(() => _drinks = p),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 8),
            _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _save,
                    child: const Text('Save changes', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
          ],
        ),
      ),
    );
  }
}
