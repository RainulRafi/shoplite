import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/money/money.dart';
import 'package:shoplite/features/addresses/data/firestore_address_repository.dart';
import 'package:shoplite/features/addresses/domain/address.dart';
import 'package:shoplite/features/profile/data/firestore_profile_repository.dart';
import 'package:shoplite/features/profile/domain/profile_data.dart';
import 'package:shoplite/features/settings/data/account_data_repository.dart';
import 'package:shoplite/features/settings/data/composite_account_data_repository.dart';
import 'package:shoplite/features/settings/data/firestore_account_data_repository.dart';
import 'package:shoplite/features/wishlist/data/firestore_wishlist_repository.dart';
import 'package:shoplite/features/wishlist/domain/wishlist_item.dart';

class _Recorder implements AccountDataRepository {
  final String name;
  final List<String> log;
  final bool fails;

  _Recorder(this.name, this.log, {this.fails = false});

  @override
  Future<void> eraseOwner(String ownerId) async {
    log.add('$name:$ownerId');
    if (fails) throw Exception('$name failed');
  }
}

WishlistItem _item(int id) => WishlistItem(
  productId: id,
  title: 'P$id',
  thumbnail: '',
  listPrice: const Money(1000),
  unitPrice: const Money(1000),
  discountPercent: 0,
  addedAt: DateTime(2026, 1, 1),
);

final Address _address = Address(
  label: AddressLabel.home,
  fullName: 'Rahim Uddin',
  phone: '01712345678',
  division: 'Dhaka',
  district: 'Dhaka',
  area: 'Mirpur',
  line1: 'House 5, Road 3',
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  group('erasing the Firestore data of one owner', () {
    late FakeFirebaseFirestore db;

    setUp(() => db = FakeFirebaseFirestore());

    Future<void> seed(String owner) async {
      await FirestoreWishlistRepository(db).add(owner, _item(1));
      await FirestoreAddressRepository(db).insert(owner, _address);
      await FirestoreProfileRepository(db).save(
        owner,
        const ProfileOverride(firstName: 'A', lastName: '', phone: ''),
      );
    }

    test(
      'removes the wishlist, addresses and profile of that owner only',
      () async {
        await seed('user:a');
        await seed('user:b');

        await FirestoreAccountDataRepository(db).eraseOwner('user:a');

        expect(
          await FirestoreWishlistRepository(db).loadAll('user:a'),
          isEmpty,
        );
        expect(await FirestoreAddressRepository(db).loadAll('user:a'), isEmpty);
        expect(await FirestoreProfileRepository(db).load('user:a'), isNull);

        expect(
          await FirestoreWishlistRepository(db).loadAll('user:b'),
          hasLength(1),
        );
        expect(
          await FirestoreAddressRepository(db).loadAll('user:b'),
          hasLength(1),
        );
        expect(await FirestoreProfileRepository(db).load('user:b'), isNotNull);
      },
    );

    test('a long wishlist is removed across several batches', () async {
      final col = db.collection('users').doc('a').collection('wishlist');
      for (var i = 0; i < 450; i++) {
        await col.doc('$i').set({'productId': i});
      }

      await FirestoreAccountDataRepository(db).eraseOwner('user:a');

      expect((await col.get()).docs, isEmpty);
    });
  });

  group('erasing from several places', () {
    test('runs them in the given order', () async {
      final log = <String>[];
      final repo = CompositeAccountDataRepository([
        _Recorder('cloud', log),
        _Recorder('local', log),
      ]);

      await repo.eraseOwner('user:a');

      expect(log, ['cloud:user:a', 'local:user:a']);
    });

    test('stops at the first failure and leaves the rest untouched', () async {
      final log = <String>[];
      final repo = CompositeAccountDataRepository([
        _Recorder('cloud', log, fails: true),
        _Recorder('local', log),
      ]);

      await expectLater(repo.eraseOwner('user:a'), throwsA(isA<Exception>()));

      expect(log, ['cloud:user:a']);
    });
  });
}
