import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/auth_service.dart';
import 'package:itcs444_coffee_app/auth_profiles/services/profile_service.dart';
import 'package:itcs444_coffee_app/auth_profiles/validators.dart';

// Step 1: Define the AuthController class that extends ChangeNotifier to manage authentication state and user profile information.
class AuthController extends ChangeNotifier {
  final _service = AuthService();
  final _profiles = ProfileService();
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

  // Clears an old error when the user moves between the login and register screens.
  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

// Step 2: Implement the register method to handle user registration, including input validation, calling the AuthService, and updating the state accordingly.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    // The screens validate too, but the controller never trusts its input.
    final problem = Validators.name(name) ??
        Validators.email(email) ??
        Validators.password(password) ??
        (role == 'customer' || role == 'owner' ? null : 'Please choose an account type');
    if (problem != null) {
      error = problem;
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
    if (Validators.email(email) != null || password.isEmpty) {
      error = Validators.email(email) ?? 'Please enter your password';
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

// Step 5: Password reset. Returns null on success, otherwise an error message.
  Future<String?> sendPasswordReset(String email) async {
    final problem = Validators.email(email);
    if (problem != null) return problem;
    try {
      await _service.sendPasswordReset(email.trim());
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

// Step 6: Save profile changes. Returns null on success, otherwise an error message.
  Future<String?> updateProfile(AppUser updated) async {
    if (updated.id != uid) return 'You can only edit your own profile';
    try {
      await _profiles.updateUser(updated);
      user = updated;
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
