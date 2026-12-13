import 'package:itcs444_coffee_app/comparison_search/screens/compare_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/booking_calendar/booking.dart';
import 'package:provider/provider.dart';

import '../../auth_profiles/controllers/auth_controller.dart';
import '../widgets/app_navigation_bar.dart';
import '../screens/customer_dashboard.dart';
import '../../auth_profiles/screens/explore_cafe_screen.dart';
import '../widgets/fade_slide_animation.dart';
import '../../auth_profiles/screens/profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _selectedIndex = 0;

  List<Widget> get _pages => [
  FadeSlideAnimation(
    child: CustomerDashboard(
      onExplore: () {
        setState(() {
          _selectedIndex = 1;
        });
      },
    ),
  ),
  const ExploreCafeScreen(),
  const CompareScreen(),
  const BookingHome(),
  const ProfileScreen(),
];

  final List<String> _titles = const [
    'Cafévia',
    'Explore',
    'Compare',
    'My Bookings',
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
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.compare_arrows_outlined),
            activeIcon: Icon(Icons.compare_arrows),
            label: 'Compare',
            ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Bookings',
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