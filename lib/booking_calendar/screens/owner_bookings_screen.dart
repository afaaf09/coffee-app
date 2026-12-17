import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/profile_service.dart';
import 'package:itcs444_coffee_app/booking_calendar/booking.dart';
import 'package:itcs444_coffee_app/booking_calendar/services/booking_service.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

enum _Tab { today, upcoming, past, cancelled }

/// Owner view of the Bookings tab: reservations made at the owner's branches.
///
/// Shown inside OwnerShell (which provides the app bar), so this screen has
/// no Scaffold/AppBar of its own.
class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({super.key});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  final _service = BookingService();
  String? _uid;
  Stream<List<Booking>>? _bookings;
  Stream<List<Branch>>? _branches;

  _Tab _tab = _Tab.today;
  String? _branchId; // null = all branches

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe once per signed-in owner.
    final uid = context.watch<AuthController>().uid;
    if (uid == _uid) return;
    _uid = uid;
    _branchId = null;
    _bookings = uid == null ? null : _service.ownerBookings(uid);
    _branches = uid == null ? null : ProfileService().watchOwnerBranches(uid);
  }

  // ------------------------------------------------------------ helpers ---

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<Booking> _forTab(List<Booking> all, _Tab tab) {
    final today = _dateOnly(DateTime.now());
    switch (tab) {
      case _Tab.today:
        return all.where((b) => !b.isCancelled && b.isOn(today)).toList()
          ..sort(Booking.byStart);
      case _Tab.upcoming:
        return all
            .where((b) => !b.isCancelled && b.day.isAfter(today))
            .toList()
          ..sort(Booking.byStart);
      case _Tab.past:
        return all
            .where((b) => !b.isCancelled && b.day.isBefore(today))
            .toList()
          ..sort((a, b) => Booking.byStart(b, a));
      case _Tab.cancelled:
        return all.where((b) => b.isCancelled).toList()
          ..sort((a, b) => Booking.byStart(b, a));
    }
  }

  String _tabLabel(_Tab tab) => const {
        _Tab.today: 'Today',
        _Tab.upcoming: 'Upcoming',
        _Tab.past: 'Past',
        _Tab.cancelled: 'Cancelled',
      }[tab]!;

  Future<void> _setStatus(Booking b, String status, String message) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.setStatus(
        b.id,
        status,
        cancelledBy: status == Booking.cancelled ? 'owner' : '',
      );
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update booking: $e')),
      );
    }
  }

  Future<void> _confirmCancel(Booking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text(
          '${b.name}\'s table for ${b.guests} on ${b.date} at ${b.time} '
          'will be cancelled. The customer will see it as cancelled by the cafe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (ok == true) await _setStatus(b, Booking.cancelled, 'Booking cancelled.');
  }

  void _openCalendar() {
    final uid = _uid;
    if (uid == null) return;
    final branchId = _branchId;
    final stream = branchId == null
        ? _service.ownerBookings(uid)
        : _service.ownerBookings(uid).map(
            (list) => list.where((b) => b.branchId == branchId).toList());
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WeeklyCalendarScreen(
          bookings: stream,
          title: 'Cafe Schedule',
          subtitle: 'Reservations at your cafes this week.',
        ),
      ),
    );
  }

  // -------------------------------------------------------------- build ---

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Branch>>(
      stream: _branches,
      builder: (context, branchSnap) {
        final branches = branchSnap.data ?? const <Branch>[];
        return StreamBuilder<List<Booking>>(
          stream: _bookings,
          builder: (context, snap) {
            if (snap.hasError) {
              return _message(
                Icons.error_outline,
                'Could not load bookings',
                '${snap.error}',
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data!
                .where((b) => _branchId == null || b.branchId == _branchId)
                .toList();
            return _content(all, branches);
          },
        );
      },
    );
  }

  Widget _content(List<Booking> all, List<Branch> branches) {
    final todays = _forTab(all, _Tab.today);
    final upcoming = _forTab(all, _Tab.upcoming);
    final guestsToday = todays
        .where((b) => b.status != Booking.noShow)
        .fold<int>(0, (sum, b) => sum + b.guests);
    final needsUpdate = all
        .where((b) => b.isConfirmed && b.startsAt.isBefore(DateTime.now()))
        .length;
    final visible = _forTab(all, _tab);
    final showCafeName = branches.length > 1 && _branchId == null;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Reservations',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryText,
                ),
              ),
            ),
            SizedBox(
              width: 48,
              height: 48,
              child: ElevatedButton(
                onPressed: _openCalendar,
                style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                child: const Icon(Icons.calendar_month_outlined, size: 22),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Track and manage table bookings at your cafes.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 14),
        ),
        if (branches.length > 1) ...[
          const SizedBox(height: 18),
          _branchFilter(branches),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _stat('Today', '${todays.length}', Icons.event_outlined),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat('Guests today', '$guestsToday', Icons.people_outline),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat('Upcoming', '${upcoming.length}',
                  Icons.upcoming_outlined),
            ),
          ],
        ),
        if (needsUpdate > 0) ...[
          const SizedBox(height: 14),
          _attentionBanner(needsUpdate),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _Tab.values.map((tab) {
            final selected = tab == _tab;
            final count = _forTab(all, tab).length;
            return ChoiceChip(
              label: Text('${_tabLabel(tab)} ($count)'),
              selected: selected,
              onSelected: (_) => setState(() => _tab = tab),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.lightAccent,
              showCheckmark: false,
              labelStyle: TextStyle(
                color: selected ? AppColors.background : AppColors.primaryText,
                fontWeight: FontWeight.w500,
              ),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          _emptyTab()
        else
          ...visible.map((b) => _OwnerBookingCard(
                booking: b,
                showCafeName: showCafeName,
                showDate: _tab != _Tab.today,
                onCompleted: () =>
                    _setStatus(b, Booking.completed, 'Marked as completed.'),
                onNoShow: () =>
                    _setStatus(b, Booking.noShow, 'Marked as no-show.'),
                onCancel: () => _confirmCancel(b),
                onUndo: () =>
                    _setStatus(b, Booking.confirmed, 'Booking restored.'),
              )),
      ],
    );
  }

  Widget _branchFilter(List<Branch> branches) {
    Widget chip(String label, String? id) {
      final selected = _branchId == id;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _branchId = id),
        selectedColor: AppColors.secondary,
        backgroundColor: AppColors.background,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? AppColors.background : AppColors.primaryText,
          fontSize: 13,
        ),
        side: BorderSide(
          color: selected ? AppColors.secondary : AppColors.border,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('All branches', null),
          ...branches.map((b) => Padding(
                padding: const EdgeInsets.only(left: 8),
                child: chip(b.displayName, b.id),
              )),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.secondary),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _attentionBanner(int count) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.secondary),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              count == 1
                  ? '1 booking has started. Mark it as completed or no-show.'
                  : '$count bookings have started. Mark them as completed or no-show.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyTab() {
    final text = const {
      _Tab.today: 'No bookings for today',
      _Tab.upcoming: 'No upcoming bookings',
      _Tab.past: 'No past bookings',
      _Tab.cancelled: 'No cancelled bookings',
    }[_tab]!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 35),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_available_outlined,
            size: 45,
            color: AppColors.secondary,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'New reservations appear here as customers book.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _message(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 45, color: AppColors.secondary),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One reservation with the owner's actions.
class _OwnerBookingCard extends StatelessWidget {
  final Booking booking;
  final bool showCafeName;
  final bool showDate;
  final VoidCallback onCompleted;
  final VoidCallback onNoShow;
  final VoidCallback onCancel;
  final VoidCallback onUndo;

  const _OwnerBookingCard({
    required this.booking,
    required this.showCafeName,
    required this.showDate,
    required this.onCompleted,
    required this.onNoShow,
    required this.onCancel,
    required this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final started = !b.startsAt.isAfter(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: b.isConfirmed ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          showDate ? '${b.date}  ·  ${b.time}' : b.time,
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      StatusBadge(booking: b),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryText,
                    ),
                  ),
                  if (showCafeName) ...[
                    const SizedBox(height: 2),
                    Text(
                      b.cafe,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _info(Icons.people_outline,
                          '${b.guests} ${b.guests == 1 ? 'guest' : 'guests'}'),
                      _info(Icons.phone_outlined, b.phone),
                    ],
                  ),
                  if (b.request.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.lightAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '"${b.request}"',
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _actions(started),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(bool started) {
    final b = booking;

    // Confirmed and the table time has arrived: record what happened.
    if (b.isConfirmed && started) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: onCompleted,
              child: const Text('Completed'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: onNoShow,
              child: const Text('No-show'),
            ),
          ),
        ],
      );
    }

    // Confirmed and still in the future: the cafe can cancel it.
    if (b.isConfirmed) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onCancel,
          child: const Text('Cancel Booking'),
        ),
      );
    }

    // Completed / no-show can be undone if marked by mistake.
    if (b.status == Booking.completed || b.status == Booking.noShow) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onUndo,
          icon: const Icon(Icons.undo, size: 18),
          label: const Text('Undo'),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _info(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.secondaryText),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
      ],
    );
  }
}
