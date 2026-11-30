import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get changes => _auth.authStateChanges();

  /// Google sign-in (primary).
  Future<void> signInWithGoogle() async {
    final account = await GoogleSignIn().signIn();
    if (account == null) {
      throw Exception('Google sign-in was cancelled');
    }
    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(accessToken: tokens.accessToken, idToken: tokens.idToken);
    await _auth.signInWithCredential(credential);
  }

  /// Email/password (backup so the demo never depends on Google config alone).
  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> registerWithEmail(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
