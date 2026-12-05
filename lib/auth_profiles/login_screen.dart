import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';
import 'package:itcs444_coffee_app/auth_profiles/register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          const SizedBox(height: 16),
          if (c.error != null)
            Text(c.error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),
          c.isLoading
              ? const CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: () => c.login(_email.text, _password.text),
                  child: const Text('Login'),
                ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            child: const Text('Create an account'),
          ),
        ]),
      ),
    );
  }
}
