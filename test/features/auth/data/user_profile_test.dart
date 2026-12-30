import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/auth/data/auth_user.dart';
import 'package:shoplite/features/auth/data/user_profile.dart';

void main() {
  group('building a profile from a Firebase user', () {
    test('the display name is split into first and last name', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(uid: 'u1', displayName: 'Emily Johnson'),
      );

      expect(p.firstName, 'Emily');
      expect(p.lastName, 'Johnson');
      expect(p.fullName, 'Emily Johnson');
      expect(p.initials, 'EJ');
    });

    test('a middle name stays with the last name', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(uid: 'u1', displayName: 'Emily Rose Johnson'),
      );

      expect(p.firstName, 'Emily');
      expect(p.lastName, 'Rose Johnson');
    });

    test('extra spaces in the name are ignored', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(uid: 'u1', displayName: '  Emily    Johnson '),
      );

      expect(p.fullName, 'Emily Johnson');
    });

    test('with no name the start of the email is the username', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(uid: 'u1', email: 'emily@x.test'),
      );

      expect(p.username, 'emily');
      expect(p.fullName, 'emily');
    });

    test('a phone-only user uses the phone number as the username', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(uid: 'u1', phoneNumber: '+8801712345678'),
      );

      expect(p.username, '+8801712345678');
      expect(p.phone, '+8801712345678');
      expect(p.email, '');
    });

    test('a user with nothing but a uid falls back to the uid', () {
      final p = UserProfile.fromAuthUser(const AuthUser(uid: 'u1'));

      expect(p.username, 'u1');
      expect(p.initials, 'U');
    });

    test('the uid becomes the id and the rest is carried over', () {
      final p = UserProfile.fromAuthUser(
        const AuthUser(
          uid: 'abc123',
          email: 'a@b.co',
          photoUrl: 'https://x.test/me.png',
          emailVerified: true,
        ),
      );

      expect(p.id, 'abc123');
      expect(p.image, 'https://x.test/me.png');
      expect(p.emailVerified, isTrue);
    });
  });
  test('the sign-in methods are carried over', () {
    final p = UserProfile.fromAuthUser(
      const AuthUser(uid: 'u1', providerIds: ['password', 'google.com']),
    );

    expect(p.providers, ['password', 'google.com']);
  });
}
