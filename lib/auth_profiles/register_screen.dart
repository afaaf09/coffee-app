import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:itcs444_coffee_app/auth_profiles/controllers/auth_controller.dart';

import '../themes/app_colors.dart';
import "../themes/app_theme.dart";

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
    if (ok && mounted)
      Navigator.pop(context); // back to the gate, which now shows home
  }

  @override
  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cafévia')),

      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Create your account',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),

                  SizedBox(height: 6),

                  Text(
                    'Your next favorite café awaits.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),

                  SizedBox(height: 28),

                  Text(
                    'Full name',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),

                  SizedBox(height: 8),

                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      hintText: 'Enter your name',
                    ),
                  ),

                  SizedBox(height: 18),

                  Text(
                    'Email address',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),

                  SizedBox(height: 8),

                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Enter your email',
                    ),
                  ),

                  SizedBox(height: 18),

                  Text(
                    'Password',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),

                  SizedBox(height: 8),

                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'At least 6 characters',
                    ),
                  ),

                  SizedBox(height: 18),

                  Text(
                    'Account type',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),

                  SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightAccent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _role,
                        isExpanded: true,
                        dropdownColor: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        icon: const Icon(Icons.keyboard_arrow_down),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          color: AppColors.primary,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'customer',
                            child: Text('Coffee Explorer'),
                          ),
                          DropdownMenuItem(
                            value: 'owner',
                            child: Text('Café Owner / Barista'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => _role = v ?? 'customer'),
                      ),
                    ),
                  ),

                  SizedBox(height: 16),

                  if (c.error != null)
                    Text(c.error!, style: const TextStyle(color: Colors.red)),

                  SizedBox(height: 8),

                  c.isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          onPressed: _submit,
                          child: const Text(
                            'Create account',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),

                  SizedBox(height: 8),

                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Sign in',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
