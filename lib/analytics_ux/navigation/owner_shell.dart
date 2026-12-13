import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/auth_profiles/screens/profile_screen.dart';
import 'package:itcs444_coffee_app/booking_calendar/booking.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../widgets/app_navigation_bar.dart';
import '../screens/owner_dashboard.dart';
import '../widgets/fade_slide_animation.dart';
//analysis 
import '../screens/owner_analytics_screen.dart';
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _selectedIndex = 0;

List<Widget> get _pages => [
  FadeSlideAnimation(
    child: OwnerDashboard(
      onBookings: () {
        setState(() {
          _selectedIndex = 1;
        });
      },
      onAnalytics: () {
        setState(() {
          _selectedIndex = 2;
        });
      },
    ),
  ),
  const BookingHome(),
  const OwnerAnalyticsScreen(),
  const ProfileScreen(),
];

  final List<String> _titles = const [
    'Cafévia',
    'Manage Bookings',
    'Analytics',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () =>
                context.read<AuthController>().logout(),
          ),
        ],
      ),

      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),

      bottomNavigationBar: AppNavigationBar(
        selectedIndex: _selectedIndex,

        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'Analytics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}