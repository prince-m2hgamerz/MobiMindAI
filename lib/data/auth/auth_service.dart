import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/models/app_user.dart';

class AuthException implements Exception {
  AuthException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Firebase Authentication + Google Sign-In integration.
///
/// The rest of the app never depends on Firebase being initialized: when
/// [isAvailable] is false, callers show an explicit account-services
/// unavailable message while fully offline chat keeps working.
class AuthService {
  AuthService({this._auth});

  final FirebaseAuth? _auth;
  bool _googleInitialized = false;

  bool get isAvailable => _auth != null;

  AppUser? get currentUser => _auth?.currentUser == null
      ? null
      : _mapUser(_auth!.currentUser!);

  Stream<AppUser?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return Stream<AppUser?>.value(null);
    return auth.authStateChanges().map((u) => u == null ? null : _mapUser(u));
  }

  AppUser _mapUser(User user) => AppUser(
    uid: user.uid,
    email: user.email,
    displayName: user.displayName,
    photoUrl: user.photoURL,
    providerIds: user.providerData.map((p) => p.providerId).toList(),
  );

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final serverClientId = kGoogleServerClientId.trim();
    if (serverClientId.isEmpty) {
      throw AuthException(
        'Google Sign-In is not configured for the mobimind-ai Firebase '
        'project yet. Enable the Google provider (with a Web client) in '
        'Firebase Console, then rebuild with '
        '--dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-client-id.',
        code: 'google-not-configured',
      );
    }
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
    _googleInitialized = true;
  }

  Future<AppUser> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw AuthException(
        'Account services are not available in this build or on this device.',
        code: 'unavailable',
      );
    }
    try {
      await _ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw AuthException(
          'Google Sign-In is not supported on this platform.',
          code: 'unsupported',
        );
      }
      final GoogleSignInAccount account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException(
          'Google Sign-In did not return an ID token. Check that the app SHA-1 fingerprint is registered in Firebase.',
          code: 'missing-token',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final credentialResult = await auth.signInWithCredential(credential);
      final user = credentialResult.user;
      if (user == null) {
        throw AuthException('Google sign-in did not complete. Please try again.');
      }
      return _mapUser(user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw AuthException('Google sign-in was cancelled.', code: 'cancelled');
      }
      throw AuthException(
        'Google sign-in failed: ${e.description ?? e.code.name}',
        code: e.code.name,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e), code: e.code);
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Google sign-in failed: $e');
    }
  }

  Future<AppUser> signInWithEmail(String email, String password) async {
    final auth = _auth;
    if (auth == null) {
      throw AuthException('Account services are not available.', code: 'unavailable');
    }
    try {
      final result = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = result.user;
      if (user == null) throw AuthException('Sign-in did not complete.');
      return _mapUser(user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e), code: e.code);
    }
  }

  Future<AppUser> createAccountWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw AuthException('Account services are not available.', code: 'unavailable');
    }
    try {
      final result = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = result.user;
      if (user == null) throw AuthException('Account creation did not complete.');
      final name = displayName?.trim();
      if (name != null && name.isNotEmpty) {
        await user.updateDisplayName(name);
        await user.reload();
      }
      final refreshed = auth.currentUser ?? user;
      return _mapUser(refreshed);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e), code: e.code);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) {
      throw AuthException('Account services are not available.', code: 'unavailable');
    }
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e), code: e.code);
    }
  }

  Future<void> updateDisplayName(String name) async {
    final user = _auth?.currentUser;
    if (user == null) throw AuthException('You are not signed in.');
    try {
      await user.updateDisplayName(name.trim());
      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e), code: e.code);
    }
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    await auth.signOut();
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Google session cleanup is best-effort; Firebase sign-out succeeded.
      }
    }
  }

  /// Permanently deletes the Firebase Auth user. Call after cloud data has been
  /// removed and before wiping local data, so a failure leaves local data safe.
  Future<void> deleteAuthAccount() async {
    final user = _auth?.currentUser;
    if (user == null) throw AuthException('You are not signed in.');
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw AuthException(
          'For your security, deleting your account requires a recent sign-in. '
          'Sign out, sign in again, then retry account deletion.',
          code: e.code,
        );
      }
      throw AuthException(_authMessage(e), code: e.code);
    }
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email. Try signing in instead.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Connect and try again, or continue offline.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled for the Firebase project.';
      case 'configuration-not-found':
        return 'Account services are not set up for the mobimind-ai Firebase '
            'project yet. Enable Authentication in Firebase Console, or '
            'continue offline.';
      case 'requires-recent-login':
        return 'Please sign in again before performing this sensitive action.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}

/// Server (Web) OAuth client ID for Google Sign-In.
///
/// Defaults to the Web OAuth client (`client_type: 3`) generated by the
/// dedicated `mobimind-ai` Firebase project (matches `android/app/google-services.json`).
/// Can be overridden at build time with
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=<id>.apps.googleusercontent.com`.
const String kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue:
      '151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com',
);
