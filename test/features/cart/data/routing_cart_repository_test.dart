import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/money/money.dart';
import 'package:shoplite/features/cart/data/cart_repository.dart';
import 'package:shoplite/features/cart/data/firestore_cart_store.dart';
import 'package:shoplite/features/cart/data/routing_cart_repository.dart';
import 'package:shoplite/features/cart/domain/cart_item.dart';

import '../../../helpers/fake_cart_repository.dart';

CartItem _item(int id, {int qty = 1, int minutes = 0}) => CartItem(
  productId: id,
  title: 'P$id',
  thumbnail: '',
  listPrice: const Money(1000),
  unitPrice: const Money(1000),
  discountPercent: 0,
  quantity: qty,
  maxQuantity: 5,
  addedAt: DateTime(2026, 1, 1, 12, minutes),
);

// merge ব্যর্থ হওয়ার অবস্থা নকল করে (যেমন অফলাইন)।
class _FailingCloud extends FirestoreCartStore {
  _FailingCloud(super.db);

  @override
  Future<void> mergeIn(
    String ownerId,
    List<CartItem> guestItems,
    String? guestCoupon,
  ) => Future<void>.error(Exception('offline'));
}

void main() {
  late FakeFirebaseFirestore db;
  late FakeCartRepository local;
  late FirestoreCartStore cloud;
  late RoutingCartRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    local = FakeCartRepository();
    cloud = FirestoreCartStore(db);
    repo = RoutingCartRepository(local: local, cloud: cloud);
  });

  Future<bool> cloudCartExists(String uid) async =>
      (await db
              .collection('users')
              .doc(uid)
              .collection('data')
              .doc('cart')
              .get())
          .exists;

  test('a guest cart stays on the phone', () async {
    await repo.saveItem(guestOwner, _item(1));
    await repo.saveCoupon(guestOwner, 'SAVE10');

    expect(local.lines[guestOwner]![1], isNotNull);
    expect(local.coupons[guestOwner], 'SAVE10');
    expect(await repo.loadItems(guestOwner), hasLength(1));
    expect(await cloudCartExists('a'), isFalse);
  });

  test('a signed-in cart goes to Firestore, not to the phone', () async {
    await repo.saveItem('user:a', _item(1));
    await repo.saveCoupon('user:a', 'SAVE10');

    expect(local.lines.containsKey('user:a'), isFalse);
    expect(local.coupons.containsKey('user:a'), isFalse);
    expect((await repo.loadItems('user:a')).single.productId, 1);
    expect(await repo.loadCoupon('user:a'), 'SAVE10');
  });

  test(
    'removing an item from a signed-in cart removes it in Firestore',
    () async {
      await repo.saveItem('user:a', _item(1));
      await repo.saveItem('user:a', _item(2));

      await repo.removeItem('user:a', 1);

      expect((await repo.loadItems('user:a')).map((i) => i.productId), [2]);
    },
  );

  test('signing in moves the guest cart into the user cart', () async {
    await repo.saveItem(guestOwner, _item(1, qty: 2));
    await repo.saveItem(guestOwner, _item(2));
    await repo.saveCoupon(guestOwner, 'WELCOME5');
    await repo.saveItem('user:a', _item(1, qty: 1, minutes: 0));

    await repo.mergeGuestInto('user:a');

    final items = {
      for (final i in await repo.loadItems('user:a')) i.productId: i,
    };
    expect(items.keys.toSet(), {1, 2});
    expect(items[1]!.quantity, 3);
    expect(await repo.loadCoupon('user:a'), 'WELCOME5');

    expect(await repo.loadItems(guestOwner), isEmpty);
    expect(await repo.loadCoupon(guestOwner), isNull);
  });

  test('with nothing to merge no cloud cart is created', () async {
    await repo.mergeGuestInto('user:a');

    expect(await cloudCartExists('a'), isFalse);
  });

  test('two merges at once do not count the guest cart twice', () async {
    await repo.saveItem(guestOwner, _item(1, qty: 2));
    await repo.saveItem('user:a', _item(1, qty: 1));

    await Future.wait([
      repo.mergeGuestInto('user:a'),
      repo.mergeGuestInto('user:a'),
    ]);

    expect((await repo.loadItems('user:a')).single.quantity, 3);
  });

  test('a failed merge keeps the guest cart on the phone', () async {
    final failing = RoutingCartRepository(
      local: local,
      cloud: _FailingCloud(db),
    );
    await failing.saveItem(guestOwner, _item(1));

    await expectLater(
      failing.mergeGuestInto('user:a'),
      throwsA(isA<Exception>()),
    );

    expect(await failing.loadItems(guestOwner), hasLength(1));
  });

  test('loading the user cart still works when the merge fails', () async {
    await repo.saveItem('user:a', _item(5));
    final failing = RoutingCartRepository(
      local: local,
      cloud: _FailingCloud(db),
    );
    await failing.saveItem(guestOwner, _item(1));

    final items = await failing.loadItems('user:a');

    expect(items.map((i) => i.productId), [5]);
    expect(await failing.loadItems(guestOwner), hasLength(1));
  });

  test(
    'a guest cart left behind is merged the next time the cart loads',
    () async {
      await repo.saveItem(guestOwner, _item(1));

      final items = await repo.loadItems('user:a');

      expect(items.map((i) => i.productId), [1]);
      expect(await repo.loadItems(guestOwner), isEmpty);
    },
  );
}
