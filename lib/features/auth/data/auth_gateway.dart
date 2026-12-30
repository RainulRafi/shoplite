import 'auth_user.dart';

// ============================================
// Login-এর পেছনের কারখানার সংজ্ঞা: কোন কাজ করা যাবে, কীভাবে হবে সেটা বলে না।
// আসল কাজ করে FirebaseAuthGateway, test-এ বসে FakeAuthGateway।
// এটাই তোমার repository pattern, শুধু এবার auth-এর জন্য।
//
// সব method ব্যর্থ হলে AuthFailure ছোঁড়ে, Firebase-এর কোনো error না।
// ============================================
abstract class AuthGateway {
  // শোনা শুরু করলেই বর্তমান user (বা null) আসে, তারপর প্রতিটা বদলে (sign in, sign out,
  // email verified হওয়া, নাম বদল) নতুন মান আসে।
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

  Future<void> reauthenticateWithPassword(String password);

  Future<void> reauthenticateWithGoogle();

  Future<void> deleteAccount();

  Future<void> signOut();
}
