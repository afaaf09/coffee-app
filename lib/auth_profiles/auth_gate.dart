import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/login_screen.dart';
import '../analytics_ux/navigation/customer_shell.dart';
import '../analytics_ux/navigation/owner_shell.dart';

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
    if (c.role == 'owner') {
  return const OwnerShell();
}

if (c.role == 'customer') {
  return const CustomerShell();
}

return const Scaffold(
  body: Center(
    child: Text('Account role not recognized'),
  ),
);
  }
}