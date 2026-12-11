import 'dart:async';

import 'package:shoplite/features/auth/data/auth_user.dart';
import 'package:shoplite/features/auth/data/user_profile.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';

import 'fake_auth_gateway.dart';

const testUser = UserProfile(
  id: '1',
  username: 'emilys',
  firstName: 'Emily',
  lastName: 'Johnson',
  email: 'emily@x.test',
);

const testUser2 = UserProfile(
  id: '2',
  username: 'michaelw',
  firstName: 'Michael',
  lastName: 'Williams',
);

class AuthRig {
  AuthRig({AuthUser? signedInAs})
    : gateway = FakeAuthGateway(signedInAs: signedInAs);

  final FakeAuthGateway gateway;
  late final AuthProvider auth = AuthProvider(gateway);

  Future<void> signIn([UserProfile user = testUser]) async {
    final email = user.email.isNotEmpty
        ? user.email
        : '${user.username}@x.test';
    gateway.userToReturn = AuthUser(
      uid: user.id,
      email: email,
      displayName: '${user.firstName} ${user.lastName}'.trim(),
    );
    await auth.signInWithEmail(email, 'pw');
  }

  void dispose() {
    auth.dispose();
    unawaited(gateway.dispose());
  }
}
