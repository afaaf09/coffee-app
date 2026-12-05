import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/login_screen.dart';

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
    return const _TempHomeScreen();
  }
}

// TEMPORARY. S5 replaces this with the role-based shells and dashboards.
class _TempHomeScreen extends StatelessWidget {
  const _TempHomeScreen();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => c.logout()),
        ],
      ),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Welcome ${c.user!.name}', style: const TextStyle(fontSize: 22)),
          Text('Role: ${c.role}'),
        ]),
      ),
    );
  }
}
