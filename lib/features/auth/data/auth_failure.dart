enum AuthFailureType {
  invalidCredentials,
  invalidEmail,
  emailAlreadyInUse,
  weakPassword,
  userDisabled,
  tooManyRequests,
  noConnection,
  notEnabled,
  cancelled,
  requiresRecentLogin,
  differentAccount,
  unknown,
}

class AuthFailure implements Exception {
  final AuthFailureType type;
  final String message;

  const AuthFailure(this.type, this.message);

  const AuthFailure.unexpected()
    : type = AuthFailureType.unknown,
      message = 'Something unexpected happened. Please try again.';

  factory AuthFailure.fromCode(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return const AuthFailure(
          AuthFailureType.invalidCredentials,
          'Incorrect email or password.',
        );
      case 'invalid-email':
        return const AuthFailure(
          AuthFailureType.invalidEmail,
          'That email address is not valid.',
        );
      case 'email-already-in-use':
        return const AuthFailure(
          AuthFailureType.emailAlreadyInUse,
          'An account with this email already exists.',
        );
      case 'weak-password':
        return const AuthFailure(
          AuthFailureType.weakPassword,
          'Choose a stronger password (at least 6 characters).',
        );
      case 'user-disabled':
        return const AuthFailure(
          AuthFailureType.userDisabled,
          'This account has been disabled.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          AuthFailureType.tooManyRequests,
          'Too many attempts. Please wait a moment and try again.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          AuthFailureType.noConnection,
          'No internet connection. Check your network and try again.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          AuthFailureType.notEnabled,
          'This sign-in method is not turned on yet.',
        );
      case 'requires-recent-login':
        return const AuthFailure(
          AuthFailureType.requiresRecentLogin,
          'For your safety, please confirm it is you and try again.',
        );
      case 'user-mismatch':
        return const AuthFailure(
          AuthFailureType.differentAccount,
          'That is a different account. Choose the one you signed in with.',
        );
      case 'canceled':
      case 'cancelled':
        return const AuthFailure(
          AuthFailureType.cancelled,
          'Sign-in was cancelled.',
        );
      default:
        return const AuthFailure.unexpected();
    }
  }

  bool get isRetryable =>
      type == AuthFailureType.noConnection ||
      type == AuthFailureType.tooManyRequests;

  @override
  String toString() => 'AuthFailure(${type.name}): $message';
}
