import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/money/money.dart';
import 'package:shoplite/features/wishlist/data/firestore_wishlist_repository.dart';
import 'package:shoplite/features/wishlist/domain/wishlist_item.dart';

WishlistItem _item(int id, {int minutes = 0}) => WishlistItem(
  productId: id,
  title: 'P$id',
  brand: id.isEven ? 'Brand' : null,
  thumbnail: 'https://x.test/$id.png',
  listPrice: const Money(1000),
  unitPrice: const Money(900),
  discountPercent: 10,
  addedAt: DateTime(2026, 1, 1, 12, minutes),
);

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreWishlistRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreWishlistRepository(db);
  });

  test('a new owner has an empty wishlist', () async {
    expect(await repo.loadAll('user:a'), isEmpty);
  });

  test('an added item comes back with every field', () async {
    await repo.add('user:a', _item(4));

    final item = (await repo.loadAll('user:a')).single;
    expect(item.productId, 4);
    expect(item.title, 'P4');
    expect(item.brand, 'Brand');
    expect(item.thumbnail, 'https://x.test/4.png');
    expect(item.listPrice.cents, 1000);
    expect(item.unitPrice.cents, 900);
    expect(item.discountPercent, 10);
    expect(item.addedAt, DateTime(2026, 1, 1, 12));
  });

  test('items come back newest first', () async {
    await repo.add('user:a', _item(1, minutes: 0));
    await repo.add('user:a', _item(2, minutes: 5));
    await repo.add('user:a', _item(3, minutes: 3));

    final ids = (await repo.loadAll('user:a')).map((i) => i.productId);
    expect(ids, [2, 3, 1]);
  });

  test('adding the same product twice keeps one copy', () async {
    await repo.add('user:a', _item(1));
    await repo.add('user:a', _item(1));

    expect(await repo.loadAll('user:a'), hasLength(1));
  });

  test('removing deletes only that product', () async {
    await repo.add('user:a', _item(1));
    await repo.add('user:a', _item(2));

    await repo.remove('user:a', 1);

    final ids = (await repo.loadAll('user:a')).map((i) => i.productId);
    expect(ids, [2]);
  });

  test('each owner sees only their own wishlist', () async {
    await repo.add('user:a', _item(1));
    await repo.add('user:b', _item(2));

    expect((await repo.loadAll('user:a')).single.productId, 1);
    expect((await repo.loadAll('user:b')).single.productId, 2);
  });

  test('items are stored under users/{uid}/wishlist/{productId}', () async {
    await repo.add('user:abc', _item(7));

    final doc = await db
        .collection('users')
        .doc('abc')
        .collection('wishlist')
        .doc('7')
        .get();
    expect(doc.exists, isTrue);
  });

  test('a guest owner is refused', () async {
    await expectLater(repo.loadAll('guest'), throwsA(isA<FormatException>()));
  });
}
