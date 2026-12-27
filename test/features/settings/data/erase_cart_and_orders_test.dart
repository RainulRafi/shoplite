import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/cart/data/firestore_cart_store.dart';
import 'package:shoplite/features/orders/data/firestore_order_repository.dart';
import 'package:shoplite/features/settings/data/firestore_account_data_repository.dart';

import '../../../helpers/order_fixtures.dart';

void main() {
  test(
    'erasing removes the cart, order counter and orders of that owner only',
    () async {
      final db = FakeFirebaseFirestore();
      final orders = FirestoreOrderRepository(db);
      final cart = FirestoreCartStore(db);

      for (final owner in ['user:a', 'user:b']) {
        await orders.place(testRequest(ownerId: owner, key: 'key-$owner'));
        await cart.saveItem(owner, testCartItem(6));
      }

      await FirestoreAccountDataRepository(db).eraseOwner('user:a');

      expect(await orders.loadAll('user:a'), isEmpty);
      expect(await cart.loadItems('user:a'), isEmpty);
      final counter = await db
          .collection('users')
          .doc('a')
          .collection('data')
          .doc('counters')
          .get();
      expect(counter.exists, isFalse);

      expect(await orders.loadAll('user:b'), hasLength(1));
      expect(await cart.loadItems('user:b'), hasLength(1));
    },
  );
}
