import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:itcs444_coffee_app/firebase_options.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/comparison_search/services/comparison_service.dart';
import 'package:itcs444_coffee_app/comparison_search/utils/branch_display.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/login_screen.dart';
import 'package:itcs444_coffee_app/booking_calendar/models/booking_model.dart';
import 'package:itcs444_coffee_app/booking_calendar/services/booking_service.dart';
import 'package:itcs444_coffee_app/booking_calendar/screens/owner_bookings_screen.dart';
import 'package:provider/provider.dart';
import '/themes/app_colors.dart';
import '/themes/app_theme.dart';

export 'package:itcs444_coffee_app/booking_calendar/models/booking_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthController(),
      child: const Cafevia(),
    ),
  );
}

class Cafevia extends StatelessWidget {
  const Cafevia({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Cafévia",
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) {
          final auth = context.watch<AuthController>();
          if (auth.user != null) return const BookingHome();
          if (auth.isLoading && auth.error == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return const LoginScreen();
        },
      ),
    );
  }
}

class Cafe {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String image;
  final String location;

  const Cafe({
    this.id = '',
    this.ownerId = '',
    required this.name,
    required this.description,
    required this.image,
    required this.location,
  });

  factory Cafe.fromBranch(Branch b) {
    final description = b.categoryTags.isNotEmpty
        ? b.categoryTags.join(' · ')
        : 'Hours today: ${b.todayHours}';
    return Cafe(
      id: b.id,
      ownerId: b.ownerId,
      name: b.displayName,
      description: description,
      image: b.coverPhoto,
      location: b.area.isEmpty ? 'Bahrain' : '${b.area}, Bahrain',
    );
  }
}

Stream<List<Cafe>> cafesStream() {
  return ComparisonService().branchesStream().map((branches) {
    final active = branches.where((b) => b.isActive).toList()
      ..sort((a, b) => a.cafeName.compareTo(b.cafeName));
    return active.map(Cafe.fromBranch).toList();
  });
}

class BookingHome extends StatelessWidget {
  const BookingHome({super.key});

  @override
  Widget build(BuildContext context) {
    final isOwner = context.watch<AuthController>().user?.isOwner ?? false;
    return isOwner ? const OwnerBookingsScreen() : const ExploreScreen();
  }
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final Stream<List<Cafe>> _cafes = cafesStream();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Cafévia"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 650) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Find your next table",
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          bookingNavigationButton(context),
                          calendarNavigationButton(context),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Find your next table",
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                    bookingNavigationButton(context),
                    const SizedBox(width: 8),
                    calendarNavigationButton(context),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              "Discover places and reserve your table.",
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<Cafe>>(
              stream: _cafes,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return cafesMessage(
                    Icons.error_outline,
                    "Could not load cafes",
                    "${snapshot.error}",
                  );
                }
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final cafes = snapshot.data!;
                if (cafes.isEmpty) {
                  return cafesMessage(
                    Icons.local_cafe_outlined,
                    "No cafes yet",
                    "Cafes will appear here once they are added.",
                  );
                }
                return Column(
                  children: cafes
                      .map(
                        (cafe) => CafeCard(
                          cafe: cafe,
                          onBook: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BookingScreen(cafe: cafe),
                              ),
                            );
                          },
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget cafesMessage(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 35),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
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
    );
  }

  Widget bookingNavigationButton(BuildContext context) {
  return SizedBox(
    width: 48,
    height: 48,
    child: OutlinedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const MyBookingsScreen(),
          ),
        );
      },
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
      ),
      child: const Icon(
        Icons.bookmark_outline,
        size: 22,
      ),
    ),
  );
}

  Widget calendarNavigationButton(BuildContext context) {
  return SizedBox(
    width: 48,
    height: 48,
    child: ElevatedButton(
      onPressed: () {
        final uid = context.read<AuthController>().uid;
        if (uid == null) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WeeklyCalendarScreen(
              bookings: BookingService().customerBookings(uid),
            ),
          ),
        );
      },
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.zero,
      ),
      child: const Icon(
        Icons.calendar_month_outlined,
        size: 22,
        ),
      ),
    );
  }
}

class CafeCard extends StatelessWidget {
  final Cafe cafe;
  final VoidCallback onBook;

  const CafeCard({
    super.key,
    required this.cafe,
    required this.onBook,
  });

  Widget cafeImage() {
    final placeholder = Container(
      height: 170,
      width: double.infinity,
      color: AppColors.lightAccent,
      child: const Icon(
        Icons.restaurant,
        size: 45,
        color: AppColors.secondary,
      ),
    );

    if (cafe.image.isEmpty) return placeholder;

    if (cafe.image.startsWith('http')) {
      return Image.network(
        cafe.image,
        height: 170,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }

    try {
      return Image.memory(
        base64Decode(cafe.image),
        height: 170,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } catch (_) {
      return placeholder;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.background,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cafeImage(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cafe.name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  cafe.description,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      cafe.location,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onBook,
                    child: const Text("Book a Table"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BookingScreen extends StatefulWidget {
  final Cafe cafe;

  const BookingScreen({
    super.key,
    required this.cafe,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime selectedDate = DateTime.now();
  String? selectedTime;
  int guests = 2;
  bool saving = false;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final requestController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    nameController.text = user?.name ?? '';
    phoneController.text = user?.phone ?? '';
  }

  final List<String> timeSlots = [
    "10:00 AM",
    "11:00 AM",
    "12:00 PM",
    "01:00 PM",
    "02:00 PM",
    "03:00 PM",
    "04:00 PM",
    "05:00 PM",
    "06:00 PM",
    "07:00 PM",
    "08:00 PM",
  ];

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    requestController.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 90),
      ),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  String formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> confirmBooking() async {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        selectedTime == null) {
      showMessage("Please complete all required fields.");
      return;
    }

    final uid = context.read<AuthController>().uid;
    if (uid == null) {
      showMessage("Please sign in to book a table.");
      return;
    }

    final draft = Booking(
      branchId: widget.cafe.id,
      ownerId: widget.cafe.ownerId,
      customerId: uid,
      cafe: widget.cafe.name,
      day: selectedDate,
      time: selectedTime!,
      guests: guests,
      name: nameController.text.trim(),
      phone: phoneController.text.trim(),
      request: requestController.text.trim(),
    );

    if (!draft.startsAt.isAfter(DateTime.now())) {
      showMessage("That time has already passed. Please pick a later slot.");
      return;
    }

    setState(() => saving = true);
    final Booking booking;
    try {
      booking = await BookingService().create(draft);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showMessage("Could not save your booking: $e");
      return;
    }
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BookingSuccessScreen(
          booking: booking,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Book a Table"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.cafe.name,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.cafe.location,
              style: const TextStyle(
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 28),
            const SectionTitle(title: "Select Date"),
            const SizedBox(height: 10),
            InkWell(
              onTap: chooseDate,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightAccent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        formatDate(selectedDate),
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppColors.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),
            const SectionTitle(title: "Select Time"),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: timeSlots.map((time) {
                final selected = selectedTime == time;

                return ChoiceChip(
                  label: Text(time),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => selectedTime = time);
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.lightAccent,
                  labelStyle: TextStyle(
                    color: selected
                        ? AppColors.background
                        : AppColors.primaryText,
                    fontWeight: FontWeight.w500,
                  ),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 26),
            const SectionTitle(title: "Number of Guests"),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppColors.lightAccent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.people_outline,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Guests",
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: guests > 1
                        ? () => setState(() => guests--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppColors.primary,
                  ),
                  Text(
                    "$guests",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryText,
                    ),
                  ),
                  IconButton(
                    onPressed: guests < 12
                        ? () => setState(() => guests++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const SectionTitle(title: "Your Details"),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: "Full Name *",
                hintText: "Enter your name",
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: "Phone Number *",
                hintText: "Enter your phone number",
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: requestController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Special Requests",
                hintText: "Any additional requests?",
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saving ? null : confirmBooking,
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text("Review & Confirm Booking"),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryText,
      ),
    );
  }
}

class BookingSuccessScreen extends StatelessWidget {
  final Booking booking;

  const BookingSuccessScreen({
    super.key,
    required this.booking,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Booking Confirmed"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 85,
              height: 85,
              decoration: const BoxDecoration(
                color: AppColors.lightAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                size: 55,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Your table is booked!",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Your reservation details are below.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 28),
            BookingDetailsCard(booking: booking),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: const Text("Back to Home"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingDetailsCard extends StatelessWidget {
  final Booking booking;

  const BookingDetailsCard({
    super.key,
    required this.booking,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          detailRow("Restaurant", booking.cafe),
          detailRow("Date", booking.date),
          detailRow("Time", booking.time),
          detailRow("Guests", "${booking.guests}"),
          detailRow("Name", booking.name),
          detailRow("Phone", booking.phone),
          if (booking.request.isNotEmpty)
            detailRow("Special Request", booking.request),
        ],
      ),
    );
  }

  Widget detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final Booking booking;

  const StatusBadge({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final active = booking.isConfirmed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : AppColors.lightAccent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        booking.statusLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: active ? AppColors.background : AppColors.secondaryText,
        ),
      ),
    );
  }
}

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final _service = BookingService();
  Stream<List<Booking>>? _stream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthController>().uid;
    if (uid != null) _stream = _service.customerBookings(uid);
  }

  Future<void> cancelBooking(Booking booking) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.setStatus(
        booking.id,
        Booking.cancelled,
        cancelledBy: 'customer',
      );
      messenger.showSnackBar(
        const SnackBar(content: Text("Booking cancelled.")),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text("Could not cancel: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Bookings"),
      ),
      body: StreamBuilder<List<Booking>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Text(
                  "Could not load bookings: ${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
              ),
            );
          }
          if (_stream != null && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data ?? [];
          final upcoming = all.where((b) => b.isUpcoming).toList();
          final past = all.where((b) => !b.isUpcoming).toList().reversed;
          final bookings = [...upcoming, ...past];
          return buildList(bookings);
        },
      ),
    );
  }

  Widget buildList(List<Booking> bookings) {
    return bookings.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 65,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "No bookings yet",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Your reservations will appear here.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              booking.cafe,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(booking: booking),
                        ],
                      ),
                      const SizedBox(height: 12),
                      detailLine(
                        Icons.calendar_today_outlined,
                        booking.date,
                      ),
                      detailLine(
                        Icons.access_time,
                        booking.time,
                      ),
                      detailLine(
                        Icons.people_outline,
                        "${booking.guests} guests",
                      ),
                      if (booking.isUpcoming) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => cancelBooking(booking),
                            child: const Text("Cancel Booking"),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
  }

  Widget detailLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.secondary,
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class WeeklyCalendarScreen extends StatefulWidget {
  final Stream<List<Booking>> bookings;
  final String title;
  final String subtitle;

  const WeeklyCalendarScreen({
    super.key,
    required this.bookings,
    this.title = "Your Schedule",
    this.subtitle = "View your reservations throughout the week.",
  });

  @override
  State<WeeklyCalendarScreen> createState() =>
      _WeeklyCalendarScreenState();
}

class _WeeklyCalendarScreenState extends State<WeeklyCalendarScreen> {
  DateTime selectedDate = DateTime.now();
  List<Booking> bookings = [];
  String? loadError;
  StreamSubscription<List<Booking>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.bookings.listen((list) {
      setState(() {
        loadError = null;
        bookings = list.where((b) => !b.isCancelled).toList();
      });
    }, onError: (e) {
      setState(() => loadError = "Could not load bookings: $e");
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  DateTime get weekStart {
    final date = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    return date.subtract(
      Duration(days: date.weekday - 1),
    );
  }

  DateTime get weekEnd =>
      weekStart.add(const Duration(days: 6));

  List<DateTime> get weekDays {
    return List.generate(
      7,
      (index) => weekStart.add(Duration(days: index)),
    );
  }

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month - 1];
  }

  List<Booking> get selectedDayBookings {
    return bookings.where((booking) => booking.isOn(selectedDate)).toList()
      ..sort(Booking.byStart);
  }

  bool hasBookings(DateTime date) {
    return bookings.any((booking) => booking.isOn(date));
  }

  void changeWeek(int amount) {
    setState(() {
      selectedDate = selectedDate.add(
        Duration(days: amount * 7),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Weekly Calendar"),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                selectedDate = DateTime.now();
              });
            },
            icon: const Icon(Icons.today_outlined),
            tooltip: "Today",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.subtitle,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            buildWeekHeader(),
            const SizedBox(height: 18),
            buildWeekDays(),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Daily Schedule",
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryText,
                  ),
                ),
                Text(
                  formatDate(selectedDate),
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            buildDailySchedule(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget buildWeekHeader() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => changeWeek(-1),
            icon: const Icon(Icons.chevron_left),
            color: AppColors.primary,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${monthName(weekStart.month)} ${weekStart.year}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatDate(weekStart)} - ${formatDate(weekEnd)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => changeWeek(1),
            icon: const Icon(Icons.chevron_right),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget buildWeekDays() {
    const labels = [
      "MON",
      "TUE",
      "WED",
      "THU",
      "FRI",
      "SAT",
      "SUN",
    ];

    return Row(
      children: List.generate(7, (index) {
        final day = weekDays[index];

        final isSelected =
            day.year == selectedDate.year &&
            day.month == selectedDate.month &&
            day.day == selectedDate.day;

        final now = DateTime.now();

        final isToday =
            day.year == now.year &&
            day.month == now.month &&
            day.day == now.day;

        final hasBooking = hasBookings(day);

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedDate = day;
              });
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.border,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    labels[index],
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasBooking
                          ? (isSelected
                              ? Colors.white
                              : AppColors.secondary)
                          : Colors.transparent,
                    ),
                  ),
                  if (isToday)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget buildDailySchedule() {
    if (loadError != null) {
      return Text(
        loadError!,
        style: const TextStyle(color: Colors.red, fontSize: 13),
      );
    }

    final dailyBookings = selectedDayBookings;

    if (dailyBookings.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 35,
        ),
        decoration: BoxDecoration(
          color: AppColors.lightAccent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.event_available_outlined,
              size: 45,
              color: AppColors.secondary,
            ),
            SizedBox(height: 12),
            Text(
              "No bookings for this day",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            SizedBox(height: 6),
            Text(
              "Your schedule is currently empty.",
              style: TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: dailyBookings.map((booking) {
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 5,
                height: 95,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.time,
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      booking.cafe,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 15,
                          color: AppColors.secondaryText,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${booking.guests} Guests',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 15,
                          color: AppColors.secondaryText,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            booking.name,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
