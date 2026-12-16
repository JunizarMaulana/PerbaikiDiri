import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Mendapatkan User saat ini
  User? get currentUser => _auth.currentUser;

  // Stream perubahan status autentikasi
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login Kurator dengan Email & Password
  Future<UserCredential?> loginWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential;
    } catch (e) {
      throw Exception('Gagal login: ${e.toString()}');
    }
  }

  // Register Kurator baru (opsional pendukung)
  Future<UserCredential?> registerWithEmail(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential;
    } catch (e) {
      throw Exception('Gagal registrasi: ${e.toString()}');
    }
  }

  // Logout Kurator
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
