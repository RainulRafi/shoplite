import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/profile/data/firestore_profile_repository.dart';
import 'package:shoplite/features/profile/domain/profile_data.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreProfileRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreProfileRepository(db);
  });

  test('with nothing saved there are no profile changes', () async {
    expect(await repo.load('user:a'), isNull);
  });

  test('saved changes come back', () async {
    await repo.save(
      'user:a',
      const ProfileOverride(
        firstName: 'Rahim',
        lastName: 'Uddin',
        phone: '+8801712345678',
      ),
    );

    final loaded = (await repo.load('user:a'))!;
    expect(loaded.firstName, 'Rahim');
    expect(loaded.lastName, 'Uddin');
    expect(loaded.phone, '+8801712345678');
  });

  test('saving again replaces the earlier changes', () async {
    const first = ProfileOverride(firstName: 'A', lastName: 'B', phone: '');
    const second = ProfileOverride(firstName: 'C', lastName: '', phone: '');
    await repo.save('user:a', first);
    await repo.save('user:a', second);

    final loaded = (await repo.load('user:a'))!;
    expect(loaded.firstName, 'C');
    expect(loaded.lastName, '');
  });

  test('each owner has their own profile changes', () async {
    await repo.save(
      'user:a',
      const ProfileOverride(firstName: 'A', lastName: '', phone: ''),
    );

    expect(await repo.load('user:b'), isNull);
  });

  test('the changes are stored under users/{uid}/data/profile', () async {
    await repo.save(
      'user:abc',
      const ProfileOverride(firstName: 'A', lastName: '', phone: ''),
    );

    final doc = await db
        .collection('users')
        .doc('abc')
        .collection('data')
        .doc('profile')
        .get();
    expect(doc.exists, isTrue);
  });
}
