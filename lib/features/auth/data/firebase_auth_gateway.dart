import 'package:firebase_auth/firebase_auth.dart';

import 'auth_failure.dart';
import 'auth_gateway.dart';
import 'auth_user.dart';

class FirebaseAuthGateway implements AuthGateway {
  final FirebaseAuth _auth;

  FirebaseAuthGateway({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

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
  Future<void> signOut() => _guard(() => _auth.signOut());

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
    );
  }
}
