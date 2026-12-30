import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:tonychart/firebase_options.dart';

/// Result returned from a completed Firebase Authentication sign-in or sign-up.
class FirebaseAuthResult {
  const FirebaseAuthResult({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.provider,
  });

  final String uid;
  final String email;
  final String displayName;
  final String provider; // 'google' | 'email'
}

/// Cross-platform Firebase Auth wrapper using `google_sign_in` v7 API.
/// Safely no-ops on Linux desktop (where Firebase native plugins are unavailable)
/// so the app falls back to the Rust Axum server / preview account picker.
class FirebaseAuthService {
  bool _initialized = false;
  bool _googleReady = false;

  bool get isReady => _initialized;

  FirebaseAuthResult? get currentUser {
    if (!_initialized) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final email = user.email ?? '';
    return FirebaseAuthResult(
      uid: user.uid,
      email: email,
      displayName: user.displayName ??
          (email.contains('@') ? email.split('@').first : 'User'),
      provider: user.providerData.any((p) => p.providerId == 'google.com')
          ? 'google'
          : 'email',
    );
  }

  static bool get isPlatformSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  static bool get isGoogleSignInSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<bool> initializeIfSupported() async {
    if (!isPlatformSupported) return false;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _initialized = true;
      if (isGoogleSignInSupported && !_googleReady) {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      }
      return true;
    } catch (e) {
      debugPrint('Firebase initialization skipped: $e');
      _initialized = false;
      return false;
    }
  }

  Future<FirebaseAuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Could not create Firebase user.',
      );
    }
    if (displayName.trim().isNotEmpty) {
      await user.updateDisplayName(displayName.trim());
    }
    return FirebaseAuthResult(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: displayName.trim().isNotEmpty
          ? displayName.trim()
          : (user.displayName ?? email.split('@').first),
      provider: 'email',
    );
  }

  Future<FirebaseAuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Could not sign in with Firebase.',
      );
    }
    return FirebaseAuthResult(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: user.displayName ?? email.split('@').first,
      provider: 'email',
    );
  }

  /// Opens the native OS Google account chooser (`google_sign_in` v7 `authenticate`)
  /// and exchanges the ID token for a Firebase Auth credential.
  Future<FirebaseAuthResult?> signInWithGoogle() async {
    if (!isGoogleSignInSupported) return null;
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize();
      _googleReady = true;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final googleAuth = account.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: 'Google Sign-In did not return an ID token.',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCred =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) return null;

    return FirebaseAuthResult(
      uid: user.uid,
      email: user.email ?? account.email,
      displayName: user.displayName ?? account.displayName ?? account.email,
      provider: 'google',
    );
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    if (isGoogleSignInSupported && _googleReady) {
      await GoogleSignIn.instance.signOut();
    }
    await FirebaseAuth.instance.signOut();
  }
}
