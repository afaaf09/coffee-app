import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/auth_service.dart';
// Step 1: Define the AuthController class that extends ChangeNotifier to manage authentication state and user profile information.
class AuthController extends ChangeNotifier {
  final _service = AuthService();
  StreamSubscription<String?>? _sub;

  AppUser? user;
  bool isLoading = true;
  String? error;

  // Other students read these two values.
  String? get uid => user?.id;
  String? get role => user?.role;

  AuthController() {
    _sub = _service.uidChanges().listen(_onUidChanged);
  }

  Future<void> _onUidChanged(String? uid) async {
    try {
      user = uid == null ? null : await _service.getUser(uid);
    } catch (e) {
      user = null;
      error = 'Could not load profile: $e';
    }
    isLoading = false;
    notifyListeners();
  }
// Step 2: Implement the register method to handle user registration, including input validation, calling the AuthService, and updating the state accordingly.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      error = 'Please fill in all fields';
      notifyListeners();
      return false;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _service.register(
          name: name.trim(), email: email.trim(), password: password, role: role);
      // The sign-in event can arrive before the profile is saved, so load it again.
      user = await _service.getUser(_service.currentUid!);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }
// Step 3: Implement the login method to handle user login, including input validation, calling the AuthService, and updating the state accordingly.
  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      error = 'Please enter email and password';
      notifyListeners();
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _service.login(email.trim(), password);
      // _onUidChanged finishes the loading state.
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
    }
  }
// Step 4: Implement the logout method to handle user logout by calling the AuthService and updating the state accordingly.
  Future<void> logout() => _service.logout();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
