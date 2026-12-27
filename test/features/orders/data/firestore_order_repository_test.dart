import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/cart/data/firestore_cart_store.dart';
import 'package:shoplite/features/orders/data/firestore_order_repository.dart';

import '../../../helpers/order_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreOrderRepository repo;
  late FirestoreCartStore cart;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreOrderRepository(db);
    cart = FirestoreCartStore(db);
  });

  group('placing an order', () {
    test('saves the order with its items, address and totals', () async {
      final request = testRequest();

      final placed = await repo.place(request);

      final order = placed.order;
      expect(placed.alreadyExisted, isFalse);
      expect(order.id, 1);
      expect(order.orderNumber, matches(RegExp(r'^SL-20261117-[0-9A-Z]{4}$')));
      expect(order.placedAt, t0);
      expect(order.items.single.productId, 1);
      expect(order.items.single.quantity, 2);
      expect(order.address.fullName, 'Rahim Uddin');
      expect(order.total.cents, request.totals.total.cents);
      expect(order.cancelledAt, isNull);
    });

    test('empties the cart and drops the coupon in the same step', () async {
      await cart.saveItem('user:1', testCartItem(1, qty: 2));
      await cart.saveCoupon('user:1', 'SAVE10');

      await repo.place(testRequest());

      expect(await cart.loadItems('user:1'), isEmpty);
      expect(await cart.loadCoupon('user:1'), isNull);
    });

    test('the same key a second time returns the first order', () async {
      final first = await repo.place(testRequest());

      final second = await repo.place(testRequest());

      expect(second.alreadyExisted, isTrue);
      expect(second.order.id, first.order.id);
      expect(second.order.orderNumber, first.order.orderNumber);
      expect(await repo.loadAll('user:1'), hasLength(1));
    });

    test('a retry does not touch a cart filled after the first try', () async {
      await repo.place(testRequest());
      await cart.saveItem('user:1', testCartItem(2));

      await repo.place(testRequest());

      expect((await cart.loadItems('user:1')).single.productId, 2);
    });

    test('ids count up for each user and start again for another', () async {
      final a1 = await repo.place(testRequest(key: 'k1'));
      final a2 = await repo.place(testRequest(key: 'k2'));
      final b1 = await repo.place(testRequest(ownerId: 'user:2', key: 'k3'));

      expect(a1.order.id, 1);
      expect(a2.order.id, 2);
      expect(b1.order.id, 1);
    });

    test('an order with no items is refused', () async {
      await expectLater(
        repo.place(testRequest(items: [])),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('a guest cannot place an order', () async {
      await expectLater(
        repo.place(testRequest(ownerId: 'guest')),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      'is stored in orders/{key} with the counter beside the cart',
      () async {
        await repo.place(testRequest());

        final order = await db.collection('orders').doc('key-1').get();
        expect(order.data()!['ownerUid'], '1');
        expect(order.data()!['seq'], 1);
        expect(order.data()!['cancelledAt'], isNull);

        final counter = await db
            .collection('users')
            .doc('1')
            .collection('data')
            .doc('counters')
            .get();
        expect(counter.data()!['orderSeq'], 1);
      },
    );
  });

  group('reading orders', () {
    test('the newest comes first', () async {
      await repo.place(testRequest(key: 'k1', placedAt: t0));
      await repo.place(
        testRequest(key: 'k2', placedAt: t0.add(const Duration(hours: 1))),
      );

      final ids = (await repo.loadAll('user:1')).map((o) => (o as dynamic).id);
      expect(ids, [2, 1]);
    });

    test('each user sees only their own orders', () async {
      await repo.place(testRequest(ownerId: 'user:1', key: 'k1'));
      await repo.place(testRequest(ownerId: 'user:2', key: 'k2'));

      expect(await repo.loadAll('user:1'), hasLength(1));
      expect(await repo.loadAll('user:2'), hasLength(1));
      expect(await repo.loadAll('user:3'), isEmpty);
    });

    test('load finds your own order by id and nobody else', () async {
      await repo.place(testRequest());

      expect((await repo.load('user:1', 1))!.orderNumber, startsWith('SL-'));
      expect(await repo.load('user:2', 1), isNull);
      expect(await repo.load('user:1', 99), isNull);
    });
  });

  group('cancelling', () {
    test('works early on, and shows in the order afterwards', () async {
      await repo.place(testRequest());
      final soon = t0.add(const Duration(minutes: 2));

      final ok = await repo.cancel('user:1', 1, soon);

      expect(ok, isTrue);
      expect((await repo.load('user:1', 1))!.cancelledAt, soon);
    });

    test('a second cancel does nothing', () async {
      await repo.place(testRequest());
      final soon = t0.add(const Duration(minutes: 2));
      await repo.cancel('user:1', 1, soon);

      expect(await repo.cancel('user:1', 1, soon), isFalse);
    });

    test('is refused once the order has shipped', () async {
      await repo.place(testRequest());
      final late = t0.add(const Duration(minutes: 10));

      expect(await repo.cancel('user:1', 1, late), isFalse);
      expect((await repo.load('user:1', 1))!.cancelledAt, isNull);
    });

    test('someone else cannot cancel your order', () async {
      await repo.place(testRequest());
      final soon = t0.add(const Duration(minutes: 2));

      expect(await repo.cancel('user:2', 1, soon), isFalse);
      expect((await repo.load('user:1', 1))!.cancelledAt, isNull);
    });
  });
}
