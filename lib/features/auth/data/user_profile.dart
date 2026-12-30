import 'auth_user.dart';

class UserProfile {
  final String id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String image;
  final String phone;
  final bool emailVerified;
  final List<String> providers;

  const UserProfile({
    required this.id,
    required this.username,
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.image = '',
    this.phone = '',
    this.emailVerified = false,
    this.providers = const [],
  });

  factory UserProfile.fromAuthUser(AuthUser user) {
    final parts = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final first = parts.isEmpty ? '' : parts.first;
    final last = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final emailName = user.email.contains('@')
        ? user.email.split('@').first
        : '';
    final username = emailName.isNotEmpty
        ? emailName
        : (user.phoneNumber.isNotEmpty ? user.phoneNumber : user.uid);

    return UserProfile(
      id: user.uid,
      username: username,
      email: user.email,
      firstName: first,
      lastName: last,
      image: user.photoUrl,
      phone: user.phoneNumber,
      emailVerified: user.emailVerified,
      providers: user.providerIds,
    );
  }

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? username : name;
  }

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0] : '';
    final last = lastName.isNotEmpty ? lastName[0] : '';
    final both = (first + last).toUpperCase();
    if (both.isNotEmpty) return both;
    return username.isNotEmpty ? username[0].toUpperCase() : '?';
  }
}
