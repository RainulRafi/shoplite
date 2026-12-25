import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/money/money.dart';
import 'package:shoplite/features/cart/data/firestore_cart_store.dart';
import 'package:shoplite/features/cart/domain/cart_item.dart';

CartItem _item(
  int id, {
  int qty = 1,
  int max = 5,
  int minutes = 0,
  String? brand,
}) => CartItem(
  productId: id,
  title: 'P$id',
  brand: brand,
  thumbnail: 'https://x.test/$id.png',
  listPrice: const Money(1000),
  unitPrice: const Money(900),
  discountPercent: 10,
  quantity: qty,
  maxQuantity: max,
  addedAt: DateTime(2026, 1, 1, 12, minutes),
);

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreCartStore store;

  setUp(() {
    db = FakeFirebaseFirestore();
    store = FirestoreCartStore(db);
  });

  test('a new owner has an empty cart and no coupon', () async {
    expect(await store.loadItems('user:a'), isEmpty);
    expect(await store.loadCoupon('user:a'), isNull);
  });

  test('a saved item comes back with every field', () async {
    await store.saveItem('user:a', _item(4, qty: 2, brand: 'Brand'));

    final item = (await store.loadItems('user:a')).single;
    expect(item.productId, 4);
    expect(item.title, 'P4');
    expect(item.brand, 'Brand');
    expect(item.listPrice.cents, 1000);
    expect(item.unitPrice.cents, 900);
    expect(item.discountPercent, 10);
    expect(item.quantity, 2);
    expect(item.maxQuantity, 5);
    expect(item.addedAt, DateTime(2026, 1, 1, 12));
  });

  test('saving the same product again replaces it', () async {
    await store.saveItem('user:a', _item(1, qty: 1));
    await store.saveItem('user:a', _item(1, qty: 3));

    final items = await store.loadItems('user:a');
    expect(items, hasLength(1));
    expect(items.single.quantity, 3);
  });

  test('items come back newest first', () async {
    await store.saveItem('user:a', _item(1, minutes: 0));
    await store.saveItem('user:a', _item(2, minutes: 5));
    await store.saveItem('user:a', _item(3, minutes: 3));

    final ids = (await store.loadItems('user:a')).map((i) => i.productId);
    expect(ids, [2, 3, 1]);
  });

  test('removing one product leaves the others', () async {
    await store.saveItem('user:a', _item(1));
    await store.saveItem('user:a', _item(2));

    await store.removeItem('user:a', 1);
    await store.removeItem('user:a', 99);

    final ids = (await store.loadItems('user:a')).map((i) => i.productId);
    expect(ids, [2]);
  });

  test('a coupon can be saved, read and cleared', () async {
    await store.saveCoupon('user:a', 'SAVE10');
    expect(await store.loadCoupon('user:a'), 'SAVE10');

    await store.saveCoupon('user:a', null);
    expect(await store.loadCoupon('user:a'), isNull);
  });

  test('clearing the coupon keeps the items', () async {
    await store.saveItem('user:a', _item(1));
    await store.saveCoupon('user:a', 'SAVE10');

    await store.saveCoupon('user:a', null);

    expect(await store.loadItems('user:a'), hasLength(1));
  });

  test('each owner has their own cart', () async {
    await store.saveItem('user:a', _item(1));
    await store.saveItem('user:b', _item(2));

    expect((await store.loadItems('user:a')).single.productId, 1);
    expect((await store.loadItems('user:b')).single.productId, 2);
  });

  test('the cart lives in one document, keyed by product id', () async {
    await store.saveItem('user:abc', _item(7));
    await store.saveItem('user:abc', _item(9));

    final doc = await db
        .collection('users')
        .doc('abc')
        .collection('data')
        .doc('cart')
        .get();
    final items = doc.data()!['items'] as Map;
    expect(items.keys.toSet(), {'7', '9'});
  });

  group('merging a guest cart in', () {
    test('quantities add up, capped at the stock', () async {
      await store.saveItem('user:a', _item(1, qty: 4, max: 5));
      await store.saveItem('user:a', _item(2, qty: 1));

      await store.mergeIn('user:a', [
        _item(1, qty: 3, max: 5, minutes: 5),
        _item(3, qty: 2),
      ], null);

      final items = {
        for (final i in await store.loadItems('user:a')) i.productId: i,
      };
      expect(items.keys.toSet(), {1, 2, 3});
      expect(items[1]!.quantity, 5);
      expect(items[2]!.quantity, 1);
      expect(items[3]!.quantity, 2);
    });

    test('the user keeps their own coupon', () async {
      await store.saveCoupon('user:a', 'SAVE10');

      await store.mergeIn('user:a', [_item(1)], 'WELCOME5');

      expect(await store.loadCoupon('user:a'), 'SAVE10');
    });

    test('the guest coupon is used when the user has none', () async {
      await store.mergeIn('user:a', [_item(1)], 'WELCOME5');

      expect(await store.loadCoupon('user:a'), 'WELCOME5');
    });
  });
}
