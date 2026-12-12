import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../../auth_profiles/models/branch.dart';
import '../../themes/app_colors.dart';

/// Manages the comparison details stored on a branch created in Owner Profile.
/// The branch itself is never created or deleted by this screen.
class ManageCafeServicesScreen extends StatefulWidget {
  const ManageCafeServicesScreen({super.key});

  @override
  State<ManageCafeServicesScreen> createState() =>
      _ManageCafeServicesScreenState();
}

class _ManageCafeServicesScreenState extends State<ManageCafeServicesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _espresso = TextEditingController();
  final _latte = TextEditingController();
  final _v60 = TextEditingController();

  String? _branchId;
  String? _editing; // 'all', 'prices', 'study', or 'amenities'
  bool _busy = false;

  String _wifi = 'basic';
  String _outlets = 'none';
  String _noise = 'moderate';
  int _comfort = 3;
  bool _parking = false;
  bool _outdoor = false;
  bool _studyFriendly = false;

  static const _wifiOptions = <String, String>{
    'basic': 'Basic',
    'fast': 'Fast',
    'very_fast': 'Very fast',
  };
  static const _outletOptions = <String, String>{
    'none': 'None', 'few': 'Few', 'many': 'Many',
  };
  static const _noiseOptions = <String, String>{
    'quiet': 'Quiet', 'moderate': 'Moderate', 'lively': 'Lively',
  };
  static const _comfortOptions = <String, String>{
    '1': '1 / 5', '2': '2 / 5', '3': '3 / 5',
    '4': '4 / 5', '5': '5 / 5',
  };

  @override
  void dispose() {
    _espresso.dispose();
    _latte.dispose();
    _v60.dispose();
    super.dispose();
  }

  // New branches have no explicit flag. Also recognize services created with
  // older versions of the app so they do not disappear on upgrade.
  bool _hasServices(Map<String, dynamic> data) {
    if (data['servicesConfigured'] == true) return true;
    if (data['servicesConfigured'] == false) return false;
    final prices = data['prices'];
    if (prices is Map && prices.values.any(
        (value) => value is num && value > 0)) return true;
    return data['wifiTier'] != null ||
        data['outlets'] != null ||
        data['noiseLevel'] != null ||
        data['seatingComfort'] != null ||
        data['parking'] != null ||
        data['outdoorSeating'] != null ||
        data['studyFriendly'] != null;
  }

  void _beginEdit(String section, Branch branch) {
    _espresso.text = branch.espressoPrice.toStringAsFixed(3);
    _latte.text = branch.spanishLattePrice.toStringAsFixed(3);
    _v60.text = branch.v60Price.toStringAsFixed(3);
    setState(() {
      _editing = section;
      _wifi = branch.wifiTier;
      _outlets = branch.outlets;
      _noise = branch.noiseLevel;
      _comfort = branch.seatingComfort;
      _parking = branch.parking;
      _outdoor = branch.outdoorSeating;
      _studyFriendly = branch.studyFriendly;
    });
  }

  String? _validatePrice(String? text) {
    final parsed = double.tryParse((text ?? '').trim());
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return 'Enter 0 or a valid BHD price';
    }
    if (parsed > 999 || parsed * 1000 != (parsed * 1000).roundToDouble()) {
      return 'Use up to 3 decimals';
    }
    return null;
  }

  Future<void> _save(String id, String ownerId, bool wasConfigured) async {
    if (_editing == null || _busy) return;
    if (_editing == 'all' || _editing == 'prices') {
      if (!_formKey.currentState!.validate()) return;
    }
    final changes = <String, dynamic>{};
    if (_editing == 'all' || _editing == 'prices') {
      final espresso = double.parse(_espresso.text.trim());
      final latte = double.parse(_latte.text.trim());
      final v60 = double.parse(_v60.text.trim());
      changes.addAll({
        'prices.espresso': espresso,
        'prices.spanishLatte': latte,
        'prices.v60': v60,
        'avgDrinkPrice': (espresso + latte + v60) / 3,
      });
    }
    if (_editing == 'all' || _editing == 'study') {
      changes.addAll({
        'wifiTier': _wifi,
        'outlets': _outlets,
        'noiseLevel': _noise,
        'seatingComfort': _comfort,
      });
    }
    if (_editing == 'all' || _editing == 'amenities') {
      changes.addAll({
        'parking': _parking,
        'outdoorSeating': _outdoor,
        'studyFriendly': _studyFriendly,
      });
    }
    changes['servicesConfigured'] = true;

    setState(() => _busy = true);
    try {
      final ref = FirebaseFirestore.instance.collection('branches').doc(id);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final fresh = await transaction.get(ref);
        if (!fresh.exists || fresh.data()?['ownerId'] != ownerId) {
          throw StateError('You cannot edit this branch.');
        }
        transaction.update(ref, changes);
      });
      if (!mounted) return;
      setState(() => _editing = null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(wasConfigured
            ? 'Cafe services updated successfully.'
            : 'Cafe services added successfully.'),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save services: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeServices(String id, String ownerId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove cafe services?'),
        content: const Text(
          'This removes drink prices, study details and amenities from this '
          'branch. The cafe and its bookings will NOT be deleted. '
          'Customers may no longer have complete comparison details.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove services'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      final ref = FirebaseFirestore.instance.collection('branches').doc(id);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final fresh = await transaction.get(ref);
        if (!fresh.exists || fresh.data()?['ownerId'] != ownerId) {
          throw StateError('You cannot edit this branch.');
        }
        transaction.update(ref, {
          'servicesConfigured': false,
          'prices': FieldValue.delete(),
          'avgDrinkPrice': FieldValue.delete(),
          'wifiTier': FieldValue.delete(),
          'outlets': FieldValue.delete(),
          'noiseLevel': FieldValue.delete(),
          'seatingComfort': FieldValue.delete(),
          'parking': FieldValue.delete(),
          'outdoorSeating': FieldValue.delete(),
          'studyFriendly': FieldValue.delete(),
        });
      });
      if (!mounted) return;
      setState(() => _editing = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Services removed. The cafe branch was kept.'),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not remove services: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = context.watch<AuthController>().user;
    if (owner == null || owner.role != 'owner') {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage Cafe Services')),
        body: const Center(child: Text('Sign in as a cafe owner to manage services.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Cafe Services')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('branches')
            .where('ownerId', isEqualTo: owner.id).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Unable to load branches. Check Firestore permissions.'),
            ));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'You do not have a cafe branch yet. Create one from your Owner Profile first.',
                textAlign: TextAlign.center,
              ),
            ));
          }
          final selected = docs.any((doc) => doc.id == _branchId)
              ? _branchId! : docs.first.id;
          final document = docs.firstWhere((doc) => doc.id == selected);
          final branch = Branch.fromMap(document.id, document.data());
          final configured = _hasServices(document.data());
          final editingPrices = _editing == 'prices' || _editing == 'all';
          final editingStudy = _editing == 'study' || _editing == 'all';
          final editingAmenities = _editing == 'amenities' || _editing == 'all';

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('Your Cafe Services', style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                )),
                const SizedBox(height: 5),
                const Text('Manage the details customers compare.', style: TextStyle(
                  fontSize: 12, color: AppColors.secondaryText,
                )),
                const SizedBox(height: 22),
                const Text('Select branch', style: TextStyle(
                  fontSize: 12, color: AppColors.secondaryText,
                )),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  key: ValueKey(selected),
                  initialValue: selected,
                  isExpanded: true,
                  items: docs.map((doc) {
                    final b = Branch.fromMap(doc.id, doc.data());
                    return DropdownMenuItem(
                      value: b.id,
                      child: Text(
                        '${b.cafeName} — ${b.branchName.isEmpty ? b.area : b.branchName}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _busy || _editing != null ? null : (id) {
                    if (id != null) setState(() => _branchId = id);
                  },
                ),
                const SizedBox(height: 24),
                if (!configured && _editing == null) ...[
                  _panel(Column(children: [
                    const Icon(Icons.playlist_add_rounded,
                        size: 38, color: AppColors.primary),
                    const SizedBox(height: 14),
                    const Text('No services added yet', style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    )),
                    const SizedBox(height: 8),
                    const Text(
                      'Add drink prices and amenities so customers can compare this branch.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: () => _beginEdit('all', branch),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Cafe Services'),
                    )),
                  ])),
                ] else ...[
                  _sectionTitle('Drink Prices', 'prices', branch, configured),
                  const SizedBox(height: 10),
                  _panel(Column(children: [
                    _priceRow('Espresso', branch.espressoPrice, _espresso, editingPrices),
                    const Divider(height: 20),
                    _priceRow('Spanish Latte', branch.spanishLattePrice, _latte, editingPrices),
                    const Divider(height: 20),
                    _priceRow('V60 Pour-over', branch.v60Price, _v60, editingPrices),
                  ])),
                  const SizedBox(height: 24),
                  _sectionTitle('Work & Study', 'study', branch, configured),
                  const SizedBox(height: 10),
                  _panel(Column(children: [
                    _choiceRow('Wi-Fi Speed', Icons.wifi, branch.wifiTier, _wifi,
                        _wifiOptions, editingStudy, (v) => setState(() => _wifi = v)),
                    const Divider(height: 20),
                    _choiceRow('Power Outlets', Icons.power_outlined, branch.outlets,
                        _outlets, _outletOptions, editingStudy,
                        (v) => setState(() => _outlets = v)),
                    const Divider(height: 20),
                    _choiceRow('Noise Level', Icons.volume_down_outlined, branch.noiseLevel,
                        _noise, _noiseOptions, editingStudy,
                        (v) => setState(() => _noise = v)),
                    const Divider(height: 20),
                    _choiceRow('Seating Comfort', Icons.chair_outlined,
                        branch.seatingComfort.toString(), _comfort.toString(),
                        _comfortOptions, editingStudy,
                        (v) => setState(() => _comfort = int.parse(v))),
                  ])),
                  const SizedBox(height: 24),
                  _sectionTitle('Convenience & Amenities', 'amenities', branch, configured),
                  const SizedBox(height: 10),
                  _panel(Column(children: [
                    _booleanRow('Parking Available', Icons.local_parking_outlined,
                        branch.parking, _parking, editingAmenities,
                        (v) => setState(() => _parking = v)),
                    const Divider(height: 12),
                    _booleanRow('Outdoor Seating', Icons.wb_sunny_outlined,
                        branch.outdoorSeating, _outdoor, editingAmenities,
                        (v) => setState(() => _outdoor = v)),
                    const Divider(height: 12),
                    _booleanRow('Study Friendly', Icons.menu_book_outlined,
                        branch.studyFriendly, _studyFriendly, editingAmenities,
                        (v) => setState(() => _studyFriendly = v)),
                  ])),
                  const SizedBox(height: 24),
                  if (_editing == null && configured) ...[
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: () => _beginEdit('all', branch),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit All Services'),
                    )),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _busy ? null : () => _removeServices(branch.id, owner.id),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove Services'),
                    ),
                  ],
                  if (_editing != null) ...[
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: _busy
                          ? null : () => _save(branch.id, owner.id, configured),
                      icon: const Icon(Icons.save_outlined),
                      label: Text(_busy ? 'Saving...' : 'Save Services'),
                    )),
                    TextButton(
                      onPressed: _busy ? null : () => setState(() => _editing = null),
                      child: const Text('Cancel'),
                    ),
                  ],
                ],
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title, String section, Branch branch,
      bool configured) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(
      fontSize: 17, fontWeight: FontWeight.w600,
      color: AppColors.primary,
    ))),
    if (configured && _editing == null)
      TextButton.icon(
        onPressed: () => _beginEdit(section, branch),
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: const Text('Edit'),
      ),
  ]);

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

  Widget _priceRow(String name, double stored, TextEditingController controller,
      bool editing) => Row(children: [
    const Icon(Icons.local_cafe_outlined, color: AppColors.secondary),
    const SizedBox(width: 12),
    Expanded(child: Text(name, style: const TextStyle(color: AppColors.primary))),
    if (editing)
      SizedBox(width: 125, child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: _validatePrice,
        decoration: const InputDecoration(labelText: 'BHD', isDense: true),
      ))
    else
      Text(stored == 0 ? 'Not offered' : '${stored.toStringAsFixed(3)} BHD',
        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
  ]);

  Widget _choiceRow(String title, IconData icon, String stored, String draft,
      Map<String, String> labels, bool editing, ValueChanged<String> onChange) =>
    Row(children: [
      Icon(icon, color: AppColors.secondary),
      const SizedBox(width: 12),
      Expanded(child: Text(title, style: const TextStyle(color: AppColors.primary))),
      if (editing)
        SizedBox(width: 125, child: DropdownButton<String>(
          isExpanded: true,
          value: labels.containsKey(draft) ? draft : labels.keys.first,
          items: labels.entries.map((e) => DropdownMenuItem(
            value: e.key,
            child: Text(e.value, style: const TextStyle(fontSize: 12)),
          )).toList(),
          onChanged: _busy ? null : (value) {
            if (value != null) onChange(value);
          },
        ))
      else
        Text(labels[stored] ?? stored,
          style: const TextStyle(color: AppColors.secondaryText)),
    ]);

  Widget _booleanRow(String title, IconData icon, bool stored, bool draft,
      bool editing, ValueChanged<bool> onChange) => Row(children: [
    Icon(icon, color: AppColors.secondary),
    const SizedBox(width: 12),
    Expanded(child: Text(title, style: const TextStyle(color: AppColors.primary))),
    if (editing)
      Switch(value: draft, onChanged: _busy ? null : onChange)
    else
      Text(stored ? 'Yes' : 'No',
        style: const TextStyle(color: AppColors.secondaryText)),
  ]);
}
