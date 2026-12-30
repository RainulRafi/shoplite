import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/data/auth_user.dart';
import 'package:shoplite/features/auth/presentation/auth_owner.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';

import '../../../helpers/fake_auth_gateway.dart';

const _emily = AuthUser(
  uid: '1',
  email: 'emily@x.test',
  displayName: 'Emily Johnson',
);

void main() {
  late FakeAuthGateway gateway;
  late AuthProvider auth;

  setUp(() {
    gateway = FakeAuthGateway();
    auth = AuthProvider(gateway);
  });

  tearDown(() {
    auth.dispose();
    gateway.dispose();
  });

  group('opening the app', () {
    test('with no saved session the user is a guest', () async {
      await auth.restore();

      expect(auth.status, AuthStatus.signedOut);
      expect(auth.user, isNull);
      expect(auth.userOwner, isNull);
    });

    test('with a saved session the user is signed in at once', () async {
      final saved = FakeAuthGateway(signedInAs: _emily);
      final restored = AuthProvider(saved);
      addTearDown(() {
        restored.dispose();
        saved.dispose();
      });

      await restored.restore();

      expect(restored.status, AuthStatus.signedIn);
      expect(restored.user!.fullName, 'Emily Johnson');
      expect(restored.userId, '1');
      expect(restored.userOwner, 'user:1');
    });

    test('calling restore twice listens only once', () async {
      var notifications = 0;
      auth.addListener(() => notifications++);

      await auth.restore();
      await auth.restore();
      notifications = 0;

      gateway.emit(_emily);
      await pumpEventQueue();

      expect(notifications, 1);
      expect(auth.status, AuthStatus.signedIn);
    });
  });

  group('signing in', () {
    test('success signs the person in and returns no error', () async {
      await auth.restore();
      gateway.userToReturn = _emily;

      final failure = await auth.signInWithEmail('  emily@x.test ', 'pw');

      expect(failure, isNull);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user!.fullName, 'Emily Johnson');
      expect(gateway.lastEmail, 'emily@x.test');
      expect(gateway.signInCalls, 1);
    });

    test('wrong credentials are returned and nobody is signed in', () async {
      await auth.restore();
      gateway.failNextWith = AuthFailure.fromCode('wrong-password');

      final failure = await auth.signInWithEmail('emily@x.test', 'bad');

      expect(failure!.type, AuthFailureType.invalidCredentials);
      expect(auth.status, isNot(AuthStatus.signedIn));
      expect(auth.signingIn, isFalse);
    });

    test('a second sign in while signed in is ignored', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      final failure = await auth.signInWithEmail('emily@x.test', 'pw');

      expect(failure, isNull);
      expect(gateway.signInCalls, 1);
    });
  });

  group('signing in with Google', () {
    test('success signs the person in', () async {
      await auth.restore();
      gateway.userToReturn = _emily;

      final failure = await auth.signInWithGoogle();

      expect(failure, isNull);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user!.fullName, 'Emily Johnson');
      expect(gateway.googleCalls, 1);
    });

    test('closing the Google sheet comes back as cancelled', () async {
      await auth.restore();
      gateway.failNextWith = AuthFailure.fromCode('canceled');

      final failure = await auth.signInWithGoogle();

      expect(failure!.type, AuthFailureType.cancelled);
      expect(auth.status, isNot(AuthStatus.signedIn));
      expect(auth.signingIn, isFalse);
    });

    test('a failure is returned to the screen', () async {
      await auth.restore();
      gateway.failNextWith = AuthFailure.fromCode('network-request-failed');

      final failure = await auth.signInWithGoogle();

      expect(failure!.type, AuthFailureType.noConnection);
    });
  });

  group('creating an account', () {
    test('success signs in and sends the verification email', () async {
      await auth.restore();

      final failure = await auth.register(
        email: 'new@x.test',
        password: 'secret1',
        name: 'New Person',
      );

      expect(failure, isNull);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user!.fullName, 'New Person');
      expect(gateway.registerCalls, 1);
      expect(gateway.verificationCalls, 1);
    });

    test(
      'an email that is already used is returned, nothing is sent',
      () async {
        await auth.restore();
        gateway.failNextWith = AuthFailure.fromCode('email-already-in-use');

        final failure = await auth.register(
          email: 'emily@x.test',
          password: 'secret1',
        );

        expect(failure!.type, AuthFailureType.emailAlreadyInUse);
        expect(auth.status, isNot(AuthStatus.signedIn));
        expect(gateway.verificationCalls, 0);
      },
    );

    test('a failed verification email does not undo the sign up', () async {
      await auth.restore();
      gateway.failVerificationWith = AuthFailure.fromCode(
        'network-request-failed',
      );

      final failure = await auth.register(
        email: 'new@x.test',
        password: 'secret1',
      );

      expect(failure, isNull);
      expect(auth.status, AuthStatus.signedIn);
      expect(gateway.verificationCalls, 1);
    });
  });

  group('password reset', () {
    test('asks Firebase to send the email', () async {
      await auth.restore();

      final failure = await auth.sendPasswordReset(' emily@x.test ');

      expect(failure, isNull);
      expect(gateway.resetCalls, 1);
      expect(gateway.lastEmail, 'emily@x.test');
    });

    test('a failure is returned to the screen', () async {
      await auth.restore();
      gateway.failNextWith = AuthFailure.fromCode('invalid-email');

      final failure = await auth.sendPasswordReset('nope');

      expect(failure!.type, AuthFailureType.invalidEmail);
    });
  });

  group('signing out and losing the session', () {
    test('sign out clears the user and shows no notice', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      await auth.signOut();

      expect(auth.status, AuthStatus.signedOut);
      expect(auth.user, isNull);
      expect(auth.notice, isNull);
      expect(gateway.signOutCalls, 1);
    });

    test('Firebase ending the session shows a notice once', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      gateway.serverSignsOut();
      await pumpEventQueue();

      expect(auth.status, AuthStatus.signedOut);
      expect(auth.notice, AuthProvider.sessionEndedNotice);

      auth.dismissNotice();
      expect(auth.notice, isNull);
    });

    test('signing in again clears an old session notice', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');
      gateway.serverSignsOut();
      await pumpEventQueue();
      expect(auth.notice, isNotNull);

      await auth.signInWithEmail('emily@x.test', 'pw');

      expect(auth.notice, isNull);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('a profile reload that finishes after sign out is ignored', () async {
      await auth.restore();
      gateway.userToReturn = _emily;
      await auth.signInWithEmail('emily@x.test', 'pw');

      final hold = Completer<void>();
      gateway.holdReload = hold;
      final reloading = auth.loadProfile();
      await pumpEventQueue();

      await auth.signOut();
      hold.complete();
      await reloading;

      expect(auth.user, isNull);
      expect(auth.status, AuthStatus.signedOut);
    });
  });

  group('who is signed in', () {
    test('the id is the Firebase uid and the owner is built from it', () async {
      await auth.restore();
      gateway.userToReturn = _emily;
      await auth.signInWithEmail('emily@x.test', 'pw');

      expect(auth.userId, '1');
      expect(auth.userOwner, 'user:1');
    });

    test('signing out forgets the id', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      await auth.signOut();

      expect(auth.userId, isNull);
      expect(auth.userOwner, isNull);
    });

    test(
      'a verified email reaches the screen without signing in again',
      () async {
        await auth.restore();
        await auth.signInWithEmail('emily@x.test', 'pw');
        expect(auth.user!.emailVerified, isFalse);

        gateway.emit(
          const AuthUser(
            uid: '1',
            email: 'emily@x.test',
            displayName: 'Test User',
            emailVerified: true,
          ),
        );
        await pumpEventQueue();

        expect(auth.user!.emailVerified, isTrue);
      },
    );
  });

  group('deleting the account', () {
    test('it knows how the person signed in', () async {
      await auth.restore();

      await auth.signInWithEmail('emily@x.test', 'pw');
      expect(auth.usesPassword, isTrue);
      expect(auth.usesGoogle, isFalse);

      await auth.signOut();
      await auth.signInWithGoogle();
      expect(auth.usesGoogle, isTrue);
      expect(auth.usesPassword, isFalse);
    });

    test('checking the password goes to Firebase', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      final failure = await auth.reauthenticateWithPassword('secret1');

      expect(failure, isNull);
      expect(gateway.reauthPasswordCalls, 1);
      expect(gateway.lastPassword, 'secret1');
    });

    test('a wrong password is returned and nothing is deleted', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');
      gateway.failNextWith = AuthFailure.fromCode('wrong-password');

      final failure = await auth.reauthenticateWithPassword('nope');

      expect(failure!.type, AuthFailureType.invalidCredentials);
      expect(gateway.deleteCalls, 0);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('choosing another Google account is refused', () async {
      await auth.restore();
      await auth.signInWithGoogle();
      gateway.failNextWith = AuthFailure.fromCode('user-mismatch');

      final failure = await auth.reauthenticateWithGoogle();

      expect(failure!.type, AuthFailureType.differentAccount);
    });

    test('deleting signs the person out without a session notice', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');

      final failure = await auth.deleteAccount();
      await pumpEventQueue();

      expect(failure, isNull);
      expect(gateway.deleteCalls, 1);
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.user, isNull);
      expect(auth.notice, isNull);
    });

    test('a failed delete keeps the person signed in', () async {
      await auth.restore();
      await auth.signInWithEmail('emily@x.test', 'pw');
      gateway.failNextWith = AuthFailure.fromCode('requires-recent-login');

      final failure = await auth.deleteAccount();

      expect(failure!.type, AuthFailureType.requiresRecentLogin);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.notice, isNull);
    });
  });
}
