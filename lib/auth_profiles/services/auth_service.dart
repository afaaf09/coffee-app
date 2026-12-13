//Step 1: Import the necessary packages for Firebase Authentication and Firestore, as well as the AppUser model.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
//Step 2: Define the AuthService class that will handle authentication and user profile management.
class AuthService {
  //Step 3: Create instances of FirebaseAuth and FirebaseFirestore to interact with Firebase services.
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

//Step 4: Define a getter to retrieve the current user's UID, if available.
  String? get currentUid => _auth.currentUser?.uid;

  Stream<String?> uidChanges() => _auth.authStateChanges().map((u) => u?.uid);

//Step 5: Implement the register method to create a new user with email and password, and store their profile in Firestore.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      final user = AppUser(id: cred.user!.uid, role: role, name: name, email: email);
      await _db.collection('users').doc(user.id).set(user.toMap());
    } on FirebaseAuthException catch (e) {
      throw Exception(_message(e));
    }
  }

  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw Exception(_message(e));
    }
  }

  Future<void> logout() => _auth.signOut();

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_message(e));
    }
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.id, doc.data()!);
  }
//Step 6: Implement a private method to map FirebaseAuthException codes to user-friendly error messages.
  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password';
      case 'network-request-failed':
        return 'No internet connection';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again';
      case 'user-disabled':
        return 'This account has been disabled';
      default:
        return 'Authentication error: ${e.code}';
    }
  }
}
