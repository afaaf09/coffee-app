import 'package:flutter/material.dart';

import '../../auth_profiles/models/branch.dart';
import '../../themes/app_colors.dart';

/// DEMO ONLY: Local in-memory cafe services preview.
/// Uses the real Branch model and AppColors, but NEVER accesses Firebase.
/// Demo edits reset when the application restarts.
class ManageCafeServicesScreen extends StatefulWidget {
  const ManageCafeServicesScreen({super.key});

  @override
  State<ManageCafeServicesScreen> createState() =>
      _ManageCafeServicesScreenState();
}

class _ManageCafeServicesScreenState extends State<ManageCafeServicesScreen> {
  // Only for the UI preview. These are NOT Firebase documents.
  final Map<String, Map<String, dynamic>> _demoBranches = {
    'demo-seef': {
      ...Branch(
        id: 'demo-seef', ownerId: 'demo-owner',
        cafeName: 'Cafévia Demo', branchName: 'Seef Branch', area: 'Seef',
        espressoPrice: 1.200, spanishLattePrice: 2.000, v60Price: 2.500,
        wifiTier: 'fast', outlets: 'many', noiseLevel: 'quiet',
        seatingComfort: 4, parking: true,
        outdoorSeating: true, studyFriendly: true,
      ).toMap(),
      'servicesConfigured': true,
    },
    'demo-adliya': {
      ...Branch(
        id: 'demo-adliya', ownerId: 'demo-owner',
        cafeName: 'Cafévia Demo', branchName: 'Adliya Branch', area: 'Adliya',
      ).toMap(),
      'servicesConfigured': false,
    },
  };

  final _formKey = GlobalKey<FormState>();
  final _espresso = TextEditingController();
  final _latte = TextEditingController();
  final _v60 = TextEditingController();

  String? _branchId;
  String? _editing; // 'all', 'prices', 'study', or 'amenities'
  final bool _busy = false; // No asynchronous writes in this preview.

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

  bool _hasServices(Map<String, dynamic> data) =>
      data['servicesConfigured'] == true;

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

  void _save(String id, bool wasConfigured) {
    if (_editing == null || _busy) return;
    if ((_editing == 'all' || _editing == 'prices') &&
        !_formKey.currentState!.validate()) return;
    final data = _demoBranches[id]!;
    setState(() {
      if (_editing == 'all' || _editing == 'prices') {
        final espresso = double.parse(_espresso.text.trim());
        final latte = double.parse(_latte.text.trim());
        final v60 = double.parse(_v60.text.trim());
        data['prices'] = <String, dynamic>{
          'espresso': espresso, 'spanishLatte': latte, 'v60': v60,
        };
        data['avgDrinkPrice'] = (espresso + latte + v60) / 3;
      }
      if (_editing == 'all' || _editing == 'study') {
        data['wifiTier'] = _wifi;
        data['outlets'] = _outlets;
        data['noiseLevel'] = _noise;
        data['seatingComfort'] = _comfort;
      }
      if (_editing == 'all' || _editing == 'amenities') {
        data['parking'] = _parking;
        data['outdoorSeating'] = _outdoor;
        data['studyFriendly'] = _studyFriendly;
      }
      data['servicesConfigured'] = true;
      _editing = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(wasConfigured
          ? 'Demo services updated (not saved to Firebase).'
          : 'Demo services added (not saved to Firebase).'),
    ));
  }

  Future<void> _removeServices(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove cafe services?'),
        content: const Text(
          'This removes the sample services for this branch only. '
          'No real Firebase data will be changed.'),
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
    if (confirmed != true || !mounted) return;
    setState(() {
      final data = _demoBranches[id]!;
      data['servicesConfigured'] = false;
      data['prices'] = <String, dynamic>{
        'espresso': 0.0, 'spanishLatte': 0.0, 'v60': 0.0,
      };
      data['avgDrinkPrice'] = 0.0;
      data['wifiTier'] = 'basic';
      data['outlets'] = 'none';
      data['noiseLevel'] = 'moderate';
      data['seatingComfort'] = 3;
      data['parking'] = false;
      data['outdoorSeating'] = false;
      data['studyFriendly'] = false;
      _editing = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Demo services removed (not saved to Firebase).'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ids = _demoBranches.keys.toList();
    final selected = _branchId != null && _demoBranches.containsKey(_branchId)
        ? _branchId!
        : ids.first;
    final data = _demoBranches[selected]!;
    final branch = Branch.fromMap(selected, data);
    final configured = _hasServices(data);
    final editingPrices = _editing == 'prices' || _editing == 'all';
    final editingStudy = _editing == 'study' || _editing == 'all';
    final editingAmenities = _editing == 'amenities' || _editing == 'all';

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Cafe Services')),
      body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.lightAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'DEMO PREVIEW — sample branches only. Changes are temporary and do not update Firebase.',
                    style: TextStyle(fontSize: 11, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 18),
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
                  items: ids.map((id) {
                    final b = Branch.fromMap(id, _demoBranches[id]!);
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
                      onPressed: _busy ? null : () => _removeServices(branch.id),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove Services'),
                    ),
                  ],
                  if (_editing != null) ...[
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: _busy
                          ? null : () => _save(branch.id, configured),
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
