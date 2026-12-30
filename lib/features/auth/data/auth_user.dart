import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  final String uid;
  final String email;
  final String displayName;
  final String phoneNumber;
  final String photoUrl;
  final bool emailVerified;

  final List<String> providerIds;

  const AuthUser({
    required this.uid,
    this.email = '',
    this.displayName = '',
    this.phoneNumber = '',
    this.photoUrl = '',
    this.emailVerified = false,
    this.providerIds = const [],
  });
}
