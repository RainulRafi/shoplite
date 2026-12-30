import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_failure.dart';
import 'auth_gateway.dart';
import 'auth_user.dart';

class FirebaseAuthGateway implements AuthGateway {
  final FirebaseAuth _auth;

  FirebaseAuthGateway({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  Future<void>? _googleReady;

  Future<void> _ensureGoogleReady() async {
    try {
      await (_googleReady ??= GoogleSignIn.instance.initialize());
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
  }

  @override
  Stream<AuthUser?> userChanges() => _auth.userChanges().map(_toUser);

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(credential.user);
    });
  }

  @override
  Future<AuthUser> signInWithGoogle() {
    return _guard(() async {
      final account = await _authenticateWithGoogle();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure.unexpected();

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final result = await _auth.signInWithCredential(credential);
      return _requireUser(result.user);
    });
  }

  Future<GoogleSignInAccount> _authenticateWithGoogle() async {
    try {
      await _ensureGoogleReady();
      return await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      throw _googleFailure(e);
    } catch (e) {
      if (kDebugMode) debugPrint('Google sign-in setup problem: $e');
      throw const AuthFailure(
        AuthFailureType.notEnabled,
        'Google sign-in is not available right now.',
      );
    }
  }

  AuthFailure _googleFailure(GoogleSignInException e) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return AuthFailure.fromCode('canceled');
    }
    if (kDebugMode) {
      debugPrint('Google sign-in failed: ${e.code} ${e.description}');
    }
    return const AuthFailure.unexpected();
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String displayName = '',
  }) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw const AuthFailure.unexpected();

      final name = displayName.trim();
      if (name.isNotEmpty) await user.updateDisplayName(name);

      return _requireUser(_auth.currentUser);
    });
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  @override
  Future<void> sendEmailVerification() {
    final user = _auth.currentUser;
    if (user == null) return Future<void>.value();
    return _guard(() => user.sendEmailVerification());
  }

  @override
  Future<AuthUser?> reloadUser() {
    return _guard(() async {
      await _auth.currentUser?.reload();
      return _toUser(_auth.currentUser);
    });
  }

  @override
  Future<void> signOut() {
    return _guard(() async {
      await _auth.signOut();
      try {
        await _ensureGoogleReady();
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        if (kDebugMode) debugPrint('Google sign out skipped: $e');
      }
    });
  }

  @override
  Future<void> reauthenticateWithPassword(String password) {
    return _guard(() async {
      final user = _auth.currentUser;
      final email = user?.email;
      if (user == null || email == null) throw const AuthFailure.unexpected();

      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    });
  }

  @override
  Future<void> reauthenticateWithGoogle() {
    return _guard(() async {
      final user = _auth.currentUser;
      if (user == null) throw const AuthFailure.unexpected();

      final account = await _authenticateWithGoogle();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure.unexpected();

      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    });
  }

  @override
  Future<void> deleteAccount() {
    return _guard(() async {
      final user = _auth.currentUser;
      if (user == null) throw const AuthFailure.unexpected();

      await user.delete();

      try {
        await _ensureGoogleReady();
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        if (kDebugMode) debugPrint('Google sign out skipped: $e');
      }
    });
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code);
    }
  }

  AuthUser _requireUser(User? user) {
    final mapped = _toUser(user);
    if (mapped == null) throw const AuthFailure.unexpected();
    return mapped;
  }

  AuthUser? _toUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      phoneNumber: user.phoneNumber ?? '',
      photoUrl: user.photoURL ?? '',
      emailVerified: user.emailVerified,
      providerIds: [for (final p in user.providerData) p.providerId],
    );
  }
}
