import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _role = 'customer';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final c = context.read<AuthController>();
    final ok = await c.register(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      role: _role,
    );
    if (ok && mounted) Navigator.pop(context); // back to the gate, which now shows home
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password (6+ characters)'),
          ),
          const SizedBox(height: 12),
          DropdownButton<String>(
            value: _role,
            items: const [
              DropdownMenuItem(value: 'customer', child: Text('Coffee Explorer (customer)')),
              DropdownMenuItem(value: 'owner', child: Text('Cafe Owner / Barista')),
            ],
            onChanged: (v) => setState(() => _role = v ?? 'customer'),
          ),
          const SizedBox(height: 12),
          if (c.error != null)
            Text(c.error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),
          c.isLoading
              ? const CircularProgressIndicator()
              : ElevatedButton(onPressed: _submit, child: const Text('Register')),
        ]),
      ),
    );
  }
}
