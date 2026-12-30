import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';

void main() {
  group('Firebase error codes become friendly failures', () {
    const expected = <String, AuthFailureType>{
      'invalid-credential': AuthFailureType.invalidCredentials,
      'invalid-login-credentials': AuthFailureType.invalidCredentials,
      'wrong-password': AuthFailureType.invalidCredentials,
      'user-not-found': AuthFailureType.invalidCredentials,
      'invalid-email': AuthFailureType.invalidEmail,
      'email-already-in-use': AuthFailureType.emailAlreadyInUse,
      'weak-password': AuthFailureType.weakPassword,
      'user-disabled': AuthFailureType.userDisabled,
      'too-many-requests': AuthFailureType.tooManyRequests,
      'network-request-failed': AuthFailureType.noConnection,
      'operation-not-allowed': AuthFailureType.notEnabled,
      'canceled': AuthFailureType.cancelled,
      'requires-recent-login': AuthFailureType.requiresRecentLogin,
      'user-mismatch': AuthFailureType.differentAccount,
    };

    expected.forEach((code, type) {
      test('$code becomes ${type.name}', () {
        expect(AuthFailure.fromCode(code).type, type);
      });
    });
  });

  test('a wrong password and an unknown email read the same', () {
    final messages = {
      AuthFailure.fromCode('wrong-password').message,
      AuthFailure.fromCode('user-not-found').message,
      AuthFailure.fromCode('invalid-credential').message,
    };
    expect(messages.length, 1);
  });

  test('an unknown code gives a generic message', () {
    final failure = AuthFailure.fromCode('something-new');
    expect(failure.type, AuthFailureType.unknown);
    expect(failure.message, 'Something unexpected happened. Please try again.');
  });

  test('only network and rate-limit failures are worth retrying', () {
    expect(AuthFailure.fromCode('network-request-failed').isRetryable, isTrue);
    expect(AuthFailure.fromCode('too-many-requests').isRetryable, isTrue);
    expect(AuthFailure.fromCode('wrong-password').isRetryable, isFalse);
    expect(AuthFailure.fromCode('weak-password').isRetryable, isFalse);
  });
}
