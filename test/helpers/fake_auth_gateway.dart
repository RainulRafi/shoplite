import 'dart:async';

import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/data/auth_gateway.dart';
import 'package:shoplite/features/auth/data/auth_user.dart';

class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({AuthUser? signedInAs}) : _current = signedInAs;

  AuthUser? _current;
  final StreamController<AuthUser?> _events =
      StreamController<AuthUser?>.broadcast();

  AuthFailure? failNextWith;

  AuthFailure? failVerificationWith;

  Completer<void>? holdReload;

  AuthUser? userToReturn;

  int signInCalls = 0;
  int googleCalls = 0;
  int registerCalls = 0;
  int resetCalls = 0;
  int verificationCalls = 0;
  int signOutCalls = 0;
  int reauthPasswordCalls = 0;
  int reauthGoogleCalls = 0;
  int deleteCalls = 0;
  String? lastEmail;
  String? lastPassword;

  void _failIfAsked() {
    final failure = failNextWith;
    if (failure != null) {
      failNextWith = null;
      throw failure;
    }
  }

  void emit(AuthUser? user) {
    _current = user;
    _events.add(user);
  }

  void serverSignsOut() => emit(null);

  @override
  Stream<AuthUser?> userChanges() async* {
    yield _current;
    yield* _events.stream;
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    lastEmail = email.trim();
    lastPassword = password;
    _failIfAsked();
    final user =
        userToReturn ??
        AuthUser(
          uid: '1',
          email: email.trim(),
          displayName: 'Test User',
          providerIds: const ['password'],
        );
    emit(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    googleCalls++;
    _failIfAsked();
    final user =
        userToReturn ??
        const AuthUser(
          uid: '1',
          email: 'google@x.test',
          displayName: 'Google User',
          providerIds: ['google.com'],
        );
    emit(user);
    return user;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String displayName = '',
  }) async {
    registerCalls++;
    lastEmail = email.trim();
    lastPassword = password;
    _failIfAsked();
    final user =
        userToReturn ??
        AuthUser(
          uid: '1',
          email: email.trim(),
          displayName: displayName.trim(),
          providerIds: const ['password'],
        );
    emit(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetCalls++;
    lastEmail = email.trim();
    _failIfAsked();
  }

  @override
  Future<void> sendEmailVerification() async {
    verificationCalls++;
    final failure = failVerificationWith;
    if (failure != null) throw failure;
    _failIfAsked();
  }

  @override
  Future<AuthUser?> reloadUser() async {
    await holdReload?.future;
    _failIfAsked();
    return _current;
  }

  @override
  Future<void> reauthenticateWithPassword(String password) async {
    reauthPasswordCalls++;
    lastPassword = password;
    _failIfAsked();
  }

  @override
  Future<void> reauthenticateWithGoogle() async {
    reauthGoogleCalls++;
    _failIfAsked();
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    _failIfAsked();
    emit(null);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    emit(null);
  }

  Future<void> dispose() => _events.close();
}
