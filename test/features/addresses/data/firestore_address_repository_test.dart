import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/addresses/data/firestore_address_repository.dart';
import 'package:shoplite/features/addresses/domain/address.dart';

Address _address({
  int? id,
  String name = 'Rahim Uddin',
  bool isDefault = false,
  int minutes = 0,
}) => Address(
  id: id,
  label: AddressLabel.home,
  fullName: name,
  phone: '01712345678',
  division: 'Dhaka',
  district: 'Dhaka',
  area: 'Mirpur',
  line1: 'House 5, Road 3',
  postalCode: '1216',
  isDefault: isDefault,
  updatedAt: DateTime(2026, 1, 1, 12, minutes),
);

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreAddressRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreAddressRepository(db);
  });

  test('a new owner has no addresses', () async {
    expect(await repo.loadAll('user:a'), isEmpty);
  });

  test(
    'the first address becomes the default and ids count up from 1',
    () async {
      final first = await repo.insert('user:a', _address());
      final second = await repo.insert('user:a', _address(name: 'Karim'));

      expect(first, 1);
      expect(second, 2);
      final list = await repo.loadAll('user:a');
      expect(list.where((a) => a.isDefault).map((a) => a.id), [1]);
    },
  );

  test('a new default address takes over from the old one', () async {
    await repo.insert('user:a', _address());
    await repo.insert('user:a', _address(name: 'Karim', isDefault: true));

    final list = await repo.loadAll('user:a');
    expect(list.where((a) => a.isDefault), hasLength(1));
    expect(list.first.fullName, 'Karim');
  });

  test('the default comes first, then the newest', () async {
    await repo.insert('user:a', _address(minutes: 1));
    await repo.insert('user:a', _address(minutes: 2));
    await repo.insert('user:a', _address(minutes: 3));

    final ids = (await repo.loadAll('user:a')).map((a) => a.id);
    expect(ids, [1, 3, 2]);
  });

  test('an update changes that address and nothing else', () async {
    await repo.insert('user:a', _address());
    await repo.insert('user:a', _address(name: 'Karim'));

    await repo.update('user:a', _address(id: 2, name: 'Karim Hossain'));

    final list = await repo.loadAll('user:a');
    expect(list.firstWhere((a) => a.id == 2).fullName, 'Karim Hossain');
    expect(list.firstWhere((a) => a.id == 1).fullName, 'Rahim Uddin');
  });

  test('updating an address to default moves the default', () async {
    await repo.insert('user:a', _address());
    await repo.insert('user:a', _address(name: 'Karim'));

    await repo.update(
      'user:a',
      _address(id: 2, name: 'Karim', isDefault: true),
    );

    final list = await repo.loadAll('user:a');
    expect(list.where((a) => a.isDefault).map((a) => a.id), [2]);
  });

  test('updating an address that does not exist fails', () async {
    await expectLater(
      repo.update('user:a', _address(id: 99)),
      throwsA(isA<Exception>()),
    );
  });

  test('deleting the default promotes the newest remaining address', () async {
    await repo.insert('user:a', _address(minutes: 1));
    await repo.insert('user:a', _address(minutes: 2));
    await repo.insert('user:a', _address(minutes: 3));

    await repo.delete('user:a', 1);

    final list = await repo.loadAll('user:a');
    expect(list.map((a) => a.id), [3, 2]);
    expect(list.first.isDefault, isTrue);
  });

  test('deleting the last address leaves an empty book', () async {
    await repo.insert('user:a', _address());

    await repo.delete('user:a', 1);

    expect(await repo.loadAll('user:a'), isEmpty);
  });

  test('setDefault moves the default, and fails for an unknown id', () async {
    await repo.insert('user:a', _address());
    await repo.insert('user:a', _address(name: 'Karim'));

    await repo.setDefault('user:a', 2);

    final list = await repo.loadAll('user:a');
    expect(list.where((a) => a.isDefault).map((a) => a.id), [2]);
    await expectLater(repo.setDefault('user:a', 99), throwsA(isA<Exception>()));
  });

  test('an id is never reused after a delete', () async {
    await repo.insert('user:a', _address());
    await repo.delete('user:a', 1);

    final next = await repo.insert('user:a', _address(name: 'Karim'));

    expect(next, 2);
  });

  test('each owner has their own address book', () async {
    await repo.insert('user:a', _address());
    await repo.insert('user:b', _address(name: 'Karim'));

    expect((await repo.loadAll('user:a')).single.fullName, 'Rahim Uddin');
    expect((await repo.loadAll('user:b')).single.fullName, 'Karim');
  });

  test('the whole book lives in one document', () async {
    await repo.insert('user:abc', _address());
    await repo.insert('user:abc', _address(name: 'Karim'));

    final doc = await db
        .collection('users')
        .doc('abc')
        .collection('data')
        .doc('addresses')
        .get();
    final data = doc.data()!;
    expect(data['nextId'], 3);
    expect(data['items'] as List, hasLength(2));
  });
}
