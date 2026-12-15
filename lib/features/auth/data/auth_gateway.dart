import 'auth_user.dart';

abstract class AuthGateway {
  Stream<AuthUser?> userChanges();

  AuthUser? get currentUser;

  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> signInWithGoogle();

  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String displayName = '',
  });

  Future<void> sendPasswordReset(String email);

  Future<void> sendEmailVerification();

  Future<AuthUser?> reloadUser();

  Future<void> signOut();
}
