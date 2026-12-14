import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/profile_options.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/profile_service.dart';
import 'package:itcs444_coffee_app/auth_profiles/validators.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/form_widgets.dart';
import 'package:itcs444_coffee_app/auth_profiles/widgets/photo_widgets.dart';

import '../../themes/app_colors.dart';

// Create or edit a café branch: specs, amenities, prices, opening hours,
// interior photos and menu photos. Pass [branch] to edit, leave it null to create.
class BranchFormScreen extends StatefulWidget {
  final String ownerId;
  final Branch? branch;
  const BranchFormScreen({super.key, required this.ownerId, this.branch});

  @override
  State<BranchFormScreen> createState() => _BranchFormScreenState();
}

class _BranchFormScreenState extends State<BranchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProfileService();
  bool _saving = false;

  late final Branch _b = widget.branch ?? Branch(id: '', ownerId: widget.ownerId);
  bool get _isNew => widget.branch == null;

  late final _cafeName = TextEditingController(text: _b.cafeName);
  late final _branchName = TextEditingController(text: _b.branchName);
  late final _capacity =
      TextEditingController(text: _b.seatingCapacity > 0 ? '${_b.seatingCapacity}' : '');
  late final _espresso = TextEditingController(text: _price(_b.espressoPrice));
  late final _latte = TextEditingController(text: _price(_b.spanishLattePrice));
  late final _v60 = TextEditingController(text: _price(_b.v60Price));

  late String? _area = _b.area.isEmpty ? null : _b.area;
  late String _wifi = _b.wifiTier;
  late String _outlets = _b.outlets;
  late String _noise = _b.noiseLevel;
  late double _comfort = _b.seatingComfort.toDouble();
  late bool _parking = _b.parking;
  late bool _outdoor = _b.outdoorSeating;
  late bool _study = _b.studyFriendly;
  late bool _openLate = _b.openLate;
  late bool _v60Specialty = _b.categoryTags.contains('specialty_v60');
  late bool _active = _b.isActive;
  late List<String> _photos = _b.photoUrls;
  late List<String> _menuPhotos = _b.menuPhotoUrls;
  // Deep copy so cancelling the form never changes the original branch.
  late final Map<String, Map<String, dynamic>> _hours = {
    for (final e in (_b.openingHours.isEmpty ? ProfileOptions.defaultHours() : _b.openingHours).entries)
      e.key: Map<String, dynamic>.from(e.value as Map),
  };

  static String _price(double p) => p > 0 ? p.toStringAsFixed(3) : '';

  @override
  void dispose() {
    for (final c in [_cafeName, _branchName, _capacity, _espresso, _latte, _v60]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _avgPreview {
    final prices = [_espresso, _latte, _v60]
        .map((c) => double.tryParse(c.text.trim()) ?? 0)
        .where((p) => p > 0);
    return prices.isEmpty ? 0 : prices.reduce((a, b) => a + b) / prices.length;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields')),
      );
      return;
    }
    setState(() => _saving = true);
    final branch = Branch(
      id: _b.id,
      ownerId: widget.ownerId,
      cafeId: _b.cafeId,
      cafeName: _cafeName.text.trim(),
      branchName: _branchName.text.trim(),
      area: _area!,
      seatingCapacity: int.parse(_capacity.text.trim()),
      openingHours: _hours,
      wifiTier: _wifi,
      outlets: _outlets,
      noiseLevel: _noise,
      seatingComfort: _comfort.round(),
      parking: _parking,
      outdoorSeating: _outdoor,
      studyFriendly: _study,
      openLate: _openLate,
      isActive: _active,
      // Category chips on the customer home screen read these tags.
      categoryTags: [
        if (_study) 'best_for_study',
        if (_v60Specialty) 'specialty_v60',
        if (_openLate) 'open_late',
      ],
      espressoPrice: double.parse(_espresso.text.trim()),
      spanishLattePrice: double.parse(_latte.text.trim()),
      v60Price: double.parse(_v60.text.trim()),
      photoUrls: _photos,
      menuPhotoUrls: _menuPhotos,
    );
    try {
      await _service.saveBranch(branch);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isNew ? 'Branch created' : 'Branch updated')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Delete branch?'),
        content: Text('"${_b.cafeName}" will be removed for everyone. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await _service.deleteBranch(_b.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Branch deleted')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete: $e')));
    }
  }

  // ---------- Opening hours ----------

  TimeOfDay _parse(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts.last) ?? 0);
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _editDay(String day) async {
    final h = _hours[day]!;
    final open = await showTimePicker(
      context: context,
      initialTime: _parse(h['open'] ?? '07:00'),
      helpText: '${ProfileOptions.days[day]} — opens at',
    );
    if (open == null || !mounted) return;
    final close = await showTimePicker(
      context: context,
      initialTime: _parse(h['close'] ?? '23:00'),
      helpText: '${ProfileOptions.days[day]} — closes at',
    );
    if (close == null) return;
    setState(() {
      h['open'] = _fmt(open);
      h['close'] = _fmt(close);
    });
  }

  void _copyToAll(String day) {
    final src = _hours[day]!;
    setState(() {
      for (final d in _hours.keys) {
        _hours[d] = Map<String, dynamic>.from(src);
      }
    });
  }

  Widget _hoursEditor() {
    return Column(
      children: [
        for (final d in ProfileOptions.days.entries)
          Builder(builder: (context) {
            final h = _hours[d.key] ??= {'open': '07:00', 'close': '23:00', 'closed': false};
            final closed = h['closed'] == true;
            return Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(d.value,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primary)),
                ),
                Expanded(
                  child: closed
                      ? const Padding(
                          padding: EdgeInsets.only(left: 12),
                          child: Text('Closed', style: TextStyle(fontSize: 13, color: AppColors.secondaryText)),
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => _editDay(d.key),
                            onLongPress: () => _copyToAll(d.key),
                            child: Text('${h['open']} – ${h['close']}'),
                          ),
                        ),
                ),
                Switch(
                  value: !closed,
                  onChanged: (open) => setState(() => h['closed'] = !open),
                ),
              ],
            );
          }),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Tap a time to change it. Long-press to copy it to every day.',
            style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ),
      ],
    );
  }

  // ---------- Build ----------

  Widget _priceField(String label, TextEditingController c) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          TextFormField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'))],
            validator: Validators.price,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: '0.000', suffixText: 'BD'),
          ),
        ],
      ),
    );
  }

  Widget _switch(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 14, color: AppColors.primary)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
      value: value,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New branch' : 'Edit branch'),
        actions: [
          if (!_isNew)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete branch',
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SectionCard(
              title: 'Interior photos',
              subtitle: 'The first photo is the cover customers see.',
              children: [
                PhotoStrip(photos: _photos, max: 4, onChanged: (p) => setState(() => _photos = p)),
              ],
            ),

            SectionCard(
              title: 'Café details',
              children: [
                const FieldLabel('Café name'),
                TextFormField(
                  controller: _cafeName,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => Validators.required(v, 'the café name'),
                  decoration: const InputDecoration(hintText: 'e.g. Bean There'),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Branch name (optional)'),
                TextFormField(
                  controller: _branchName,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'e.g. City Centre'),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Area'),
                DropdownButtonFormField<String>(
                  initialValue: _area,
                  isExpanded: true,
                  hint: const Text('Choose a neighborhood'),
                  borderRadius: BorderRadius.circular(14),
                  dropdownColor: AppColors.background,
                  items: [
                    for (final a in {...ProfileOptions.areas, ?_area})
                      DropdownMenuItem(value: a, child: Text(a)),
                  ],
                  validator: (v) => v == null ? 'Please choose an area' : null,
                  onChanged: (v) => setState(() => _area = v),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Seating capacity'),
                TextFormField(
                  controller: _capacity,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) => Validators.positiveInt(v, 'seating capacity'),
                  decoration: const InputDecoration(hintText: 'Number of seats', suffixText: 'seats'),
                ),
              ],
            ),

            SectionCard(title: 'Opening hours', children: [_hoursEditor()]),

            SectionCard(
              title: 'Work & study',
              children: [
                const FieldLabel('Wi-Fi speed'),
                ChoiceChipRow(
                  options: ProfileOptions.wifiTiers,
                  value: _wifi,
                  onChanged: (v) => setState(() => _wifi = v),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Power outlets'),
                ChoiceChipRow(
                  options: ProfileOptions.outlets,
                  value: _outlets,
                  onChanged: (v) => setState(() => _outlets = v),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Noise level'),
                ChoiceChipRow(
                  options: ProfileOptions.noiseLevels,
                  value: _noise,
                  onChanged: (v) => setState(() => _noise = v),
                ),
                const SizedBox(height: 16),
                FieldLabel('Seating comfort: ${_comfort.round()} / 5'),
                Slider(
                  value: _comfort,
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: '${_comfort.round()}',
                  onChanged: (v) => setState(() => _comfort = v),
                ),
                _switch('Study friendly', 'Shown under "Best for Study"', _study,
                    (v) => setState(() => _study = v)),
              ],
            ),

            SectionCard(
              title: 'Amenities',
              children: [
                _switch('Parking', 'Parking available nearby', _parking,
                    (v) => setState(() => _parking = v)),
                _switch('Outdoor seating', 'Terrace or garden seats', _outdoor,
                    (v) => setState(() => _outdoor = v)),
                _switch('Open late', 'Shown under "Open Late"', _openLate,
                    (v) => setState(() => _openLate = v)),
                _switch('Specialty V60', 'Shown under "Specialty V60"', _v60Specialty,
                    (v) => setState(() => _v60Specialty = v)),
              ],
            ),

            SectionCard(
              title: 'Drink prices',
              subtitle: _avgPreview > 0
                  ? 'Average drink price: ${_avgPreview.toStringAsFixed(3)} BD'
                  : 'Prices in Bahraini dinar (BD).',
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _priceField('Espresso', _espresso),
                    const SizedBox(width: 10),
                    _priceField('Sp. Latte', _latte),
                    const SizedBox(width: 10),
                    _priceField('V60', _v60),
                  ],
                ),
              ],
            ),

            SectionCard(
              title: 'Menu photos',
              children: [
                PhotoStrip(photos: _menuPhotos, max: 3, onChanged: (p) => setState(() => _menuPhotos = p)),
              ],
            ),

            SectionCard(
              title: 'Visibility',
              children: [
                _switch('Visible to customers', 'Turn off to hide this branch while you set it up',
                    _active, (v) => setState(() => _active = v)),
              ],
            ),

            _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _save,
                    child: Text(_isNew ? 'Create branch' : 'Save changes',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
