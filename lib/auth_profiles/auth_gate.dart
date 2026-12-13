import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/login_screen.dart';
import '../analytics_ux/navigation/customer_shell.dart';
import '../analytics_ux/navigation/owner_shell.dart';

// Role-based routing: picks the home screen from the signed-in user's role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    if (c.user == null) {
      // Spinner only during the first check, otherwise the login screen.
      if (c.isLoading && c.error == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return const LoginScreen();
    }
    switch (c.role) {
      case 'owner':
        return const OwnerShell();
      case 'customer':
        return const CustomerShell();
      default:
        // Never leave the user stuck
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Account role not recognized'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: c.logout, child: const Text('Sign out')),
              ],
            ),
          ),
        );
    }
  }
}
