import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_failure.dart';
import '../data/auth_gateway.dart';
import '../data/auth_user.dart';
import '../data/user_profile.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthProvider extends ChangeNotifier {
  final AuthGateway _gateway;

  AuthProvider(this._gateway);

  static const String sessionEndedNotice =
      'Your session ended. Please sign in again.';

  AuthStatus _status = AuthStatus.unknown;
  UserProfile? _user;
  bool _busy = false;
  bool _profileLoading = false;
  AuthFailure? _profileError;
  String? _notice;
  bool _disposed = false;
  bool _leaving = false;

  int _session = 0;

  StreamSubscription<AuthUser?>? _subscription;
  Future<void>? _restoring;

  AuthStatus get status => _status;
  bool get isSignedIn => _status == AuthStatus.signedIn;
  UserProfile? get user => _user;
  String? get userId => isSignedIn ? _user?.id : null;
  bool get profileLoading => _profileLoading;
  AuthFailure? get profileError => _profileError;
  bool get signingIn => _busy;
  String? get notice => _notice;
  bool get usesPassword => _user?.providers.contains('password') ?? false;
  bool get usesGoogle => _user?.providers.contains('google.com') ?? false;

  Future<void> restore() => _restoring ??= _startListening();

  Future<void> _startListening() {
    final firstEvent = Completer<void>();
    _subscription = _gateway.userChanges().listen(
      (authUser) {
        _onUser(authUser);
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
      onError: (Object error) {
        if (kDebugMode) debugPrint('Auth stream error: $error');

        if (_status == AuthStatus.unknown) {
          _status = AuthStatus.signedOut;
          _notify();
        }
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
    );
    return firstEvent.future;
  }

  void _onUser(AuthUser? authUser) {
    if (authUser == null) {
      final lostSession = _status == AuthStatus.signedIn && !_leaving;
      _clearSession();
      if (lostSession) _notice = sessionEndedNotice;
      _status = AuthStatus.signedOut;
    } else {
      final profile = UserProfile.fromAuthUser(authUser);
      if (profile.id != _user?.id) _session++;
      _user = profile;
      _profileError = null;
      _notice = null;
      _status = AuthStatus.signedIn;
    }
    _notify();
  }

  void _clearSession() {
    _session++;
    _user = null;
    _profileError = null;
    _profileLoading = false;
  }

  Future<AuthFailure?> signInWithEmail(String email, String password) {
    return _run(() async {
      final user = await _gateway.signInWithEmail(
        email: email,
        password: password,
      );
      _onUser(user);
    });
  }

  Future<AuthFailure?> signInWithGoogle() {
    return _run(() async {
      final user = await _gateway.signInWithGoogle();
      _onUser(user);
    });
  }

  Future<AuthFailure?> register({
    required String email,
    required String password,
    String name = '',
  }) {
    return _run(() async {
      final user = await _gateway.registerWithEmail(
        email: email,
        password: password,
        displayName: name,
      );
      _onUser(user);

      try {
        await _gateway.sendEmailVerification();
      } on AuthFailure catch (e) {
        if (kDebugMode) debugPrint('Could not send the verification email: $e');
      }
    });
  }

  Future<AuthFailure?> sendPasswordReset(String email) {
    return _run(
      () => _gateway.sendPasswordReset(email),
      requireSignedOut: false,
    );
  }

  Future<AuthFailure?> reauthenticateWithPassword(String password) {
    return _run(
      () => _gateway.reauthenticateWithPassword(password),
      requireSignedOut: false,
    );
  }

  Future<AuthFailure?> reauthenticateWithGoogle() {
    return _run(
      () => _gateway.reauthenticateWithGoogle(),
      requireSignedOut: false,
    );
  }

  Future<AuthFailure?> deleteAccount() {
    return _run(() async {
      _leaving = true;
      try {
        await _gateway.deleteAccount();
      } finally {
        _leaving = false;
      }
      _clearSession();
      _notice = null;
      _status = AuthStatus.signedOut;
      _notify();
    }, requireSignedOut: false);
  }

  Future<AuthFailure?> _run(
    Future<void> Function() action, {
    bool requireSignedOut = true,
  }) async {
    if (_busy || (requireSignedOut && isSignedIn)) return null;
    _busy = true;
    _notify();
    try {
      await action();
      return null;
    } on AuthFailure catch (e) {
      return e;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> loadProfile() async {
    if (!isSignedIn || _profileLoading) return;

    final session = _session;
    _profileLoading = true;
    _profileError = null;
    _notify();

    try {
      final reloaded = await _gateway.reloadUser();
      if (session == _session && reloaded != null) {
        _user = UserProfile.fromAuthUser(reloaded);
      }
    } on AuthFailure catch (e) {
      if (session == _session) _profileError = e;
    } finally {
      if (session == _session) _profileLoading = false;
      _notify();
    }
  }

  Future<void> signOut() async {
    _clearSession();
    _notice = null;
    _status = AuthStatus.signedOut;
    _notify();
    try {
      await _gateway.signOut();
    } on AuthFailure catch (e) {
      if (kDebugMode) debugPrint('Sign out failed: $e');
    }
  }

  void dismissNotice() {
    if (_notice == null) return;
    _notice = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
