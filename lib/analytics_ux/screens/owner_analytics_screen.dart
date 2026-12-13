import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../themes/app_colors.dart';

/// Owner Analytics UI preview.
/// All metrics in this file are illustrative. No Firestore data is read/written.
class OwnerAnalyticsScreen extends StatefulWidget {
  const OwnerAnalyticsScreen({super.key});

  @override
  State<OwnerAnalyticsScreen> createState() => _OwnerAnalyticsScreenState();
}

class _OwnerAnalyticsScreenState extends State<OwnerAnalyticsScreen> {
  String _branch = 'seef';
  String _period = 'week';
  String _timeSlot = '18:00';
  DateTime _selectedDate = DateTime.now();

  // DEMO ONLY: Replace with the owner's actual branch IDs and bookings later.
  static const _branches = <String, String>{
    'seef': 'Demo - Seef Branch',
    'adliya': 'Demo - Adliya Branch',
  };

  // Demo totals change when the owner changes the branch or period.
  List<int> get _counts {
    if (_period == 'month') {
      return _branch == 'seef' ? [310, 42, 241, 27] : [205, 30, 156, 19];
    }
    return _branch == 'seef' ? [84, 18, 60, 6] : [54, 12, 37, 5];
  }

  List<int> get _trend {
    if (_period == 'month') {
      return _branch == 'seef' ? [65, 72, 91, 82] : [44, 53, 49, 59];
    }
    return _branch == 'seef'
        ? [8, 11, 10, 16, 21, 17, 12]
        : [6, 7, 9, 12, 14, 10, 8];
  }

  int get _totalTables => _branch == 'seef' ? 12 : 9;

  int get _reservedTables {
    // Consistent fake data so the date/time pickers visibly change the UI.
    final dateSeed = _selectedDate.year * 372 +
        _selectedDate.month * 31 + _selectedDate.day;
    final timeOffset = switch (_timeSlot) {
      '12:00' => 1,
      '15:00' => 3,
      '18:00' => 6,
      _ => 4,
    };
    return (dateSeed + timeOffset + (_branch == 'seef' ? 2 : 0)) %
        (_totalTables + 1);
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts;
    final reserved = _reservedTables;
    final rate = reserved / _totalTables;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Your cafe's performance",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                color: AppColors.primary),
          ),
          const SizedBox(height: 5),
          const Text(
            'Track reservations and customer feedback.',
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.lightAccent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'UI preview — all numbers are sample data, not live bookings.',
              style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: _filter(
                'Branch',
                DropdownButtonFormField<String>(
                  key: ValueKey('branch-$_branch'),
                  initialValue: _branch,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: _branches.entries.map((entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11)),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _branch = value);
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _filter(
                'Period',
                DropdownButtonFormField<String>(
                  key: ValueKey('period-$_period'),
                  initialValue: _period,
                  isExpanded: true,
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
                ),
              ),
            ),
          ]),
          const SizedBox(height: 26),
          _heading('Reservation overview'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _metric('Total bookings', '${counts[0]}', Icons.calendar_month_outlined)),
            const SizedBox(width: 12),
            Expanded(child: _metric('Upcoming', '${counts[1]}', Icons.schedule_outlined)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _metric('Completed', '${counts[2]}', Icons.event_available_outlined)),
            const SizedBox(width: 12),
            Expanded(child: _metric('Cancelled', '${counts[3]}', Icons.event_busy_outlined)),
          ]),
          const SizedBox(height: 26),
          _heading('Daily table reservations'),
          const SizedBox(height: 12),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text(DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                  style: const TextStyle(fontSize: 12)),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$reserved / $_totalTables',
                    style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w600,
                        color: AppColors.primary)),
                const Text('Tables reserved', style: TextStyle(fontSize: 11,
                    color: AppColors.secondaryText)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${_totalTables - reserved}', style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
                const Text('Available', style: TextStyle(fontSize: 11,
                    color: AppColors.secondaryText)),
              ]),
            ]),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: rate,
                backgroundColor: AppColors.lightAccent,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 9),
            Text('${(rate * 100).toStringAsFixed(1)}% of tables reserved for this time slot.',
                style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
          ])),
          const SizedBox(height: 26),
          _heading('Reservation trends'),
          const SizedBox(height: 12),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_period == 'week' ? 'Reservations by day' : 'Reservations by week',
                style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
            const SizedBox(height: 20),
            SizedBox(
              height: 175,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(_trend.length, (index) {
                  final value = _trend[index];
                  final maxValue = _trend.reduce((a, b) => a > b ? a : b);
                  final label = _period == 'week'
                      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index]
                      : 'W${index + 1}';
                  return Expanded(child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('$value', style: const TextStyle(fontSize: 10,
                          color: AppColors.secondaryText)),
                      const SizedBox(height: 5),
                      Container(
                        height: value / maxValue * 118,
                        decoration: BoxDecoration(
                          color: index == _trend.indexOf(maxValue)
                              ? AppColors.primary : AppColors.secondary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(label, style: const TextStyle(fontSize: 10,
                          color: AppColors.secondaryText)),
                    ]),
                  ));
                }),
              ),
            ),
          ])),
          const SizedBox(height: 26),
          _heading('Booking insights'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _metric('Busiest day', 'Friday', Icons.today_outlined,
                textValue: true)),
            const SizedBox(width: 12),
            Expanded(child: _metric('Peak booking hour', '6–7 PM', Icons.access_time,
                textValue: true)),
          ]),
          const SizedBox(height: 12),
          _panel(Row(children: [
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cancellation rate', style: TextStyle(fontSize: 13,
                    fontWeight: FontWeight.w600, color: AppColors.primary)),
                SizedBox(height: 4),
                Text('Cancelled / total bookings', style: TextStyle(fontSize: 11,
                    color: AppColors.secondaryText)),
              ],
            )),
            Text('${(counts[3] / counts[0] * 100).toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
          ])),
          const SizedBox(height: 26),
          _heading('Customer satisfaction'),
          const SizedBox(height: 12),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Average rating', style: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w600, color: AppColors.primary)),
                    SizedBox(height: 4),
                    Text('Based on 42 sample reviews',
                        style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                  ])),
              Icon(Icons.star_rounded, color: AppColors.primary),
              SizedBox(width: 5),
              Text('4.4 / 5', style: TextStyle(fontSize: 19,
                  fontWeight: FontWeight.w600, color: AppColors.primary)),
            ]),
            const SizedBox(height: 20),
            _ratingBar('Coffee quality', 4.6),
            _ratingBar('Wi-Fi reliability', 4.2),
            _ratingBar('Study vibe', 4.5),
            _ratingBar('Value for money', 4.1),
          ])),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _filter(String title, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 11,
          color: AppColors.secondaryText)),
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

  Widget _metric(String title, String value, IconData icon,
      {bool textValue = false}) => Container(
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
      Text(value, style: TextStyle(fontSize: textValue ? 17 : 23,
          fontWeight: FontWeight.w600, color: AppColors.primary)),
      const SizedBox(height: 4),
      Text(title, style: const TextStyle(fontSize: 11,
          color: AppColors.secondaryText)),
    ]),
  );

  Widget _ratingBar(String label, double value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12,
            color: AppColors.primaryText))),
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
