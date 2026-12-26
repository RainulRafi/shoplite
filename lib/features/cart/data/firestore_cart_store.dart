import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/settle_write.dart';
import '../../../core/firestore/user_paths.dart';
import '../domain/cart_item.dart';
import '../domain/cart_merge.dart';
import 'cart_cloud_mapping.dart';


class FirestoreCartStore {
  final FirebaseFirestore _db;

  FirestoreCartStore(this._db);

  DocumentReference<Map<String, dynamic>> _ref(String ownerId) =>
      userDoc(_db, ownerId).collection('data').doc('cart');

  int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<CartItem>> loadItems(String ownerId) async {
    final data = (await _ref(ownerId).get()).data();
    final items = _itemsFrom(data)
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return items;
  }

  Future<void> saveItem(String ownerId, CartItem item) {
    return settleWrite(
      _ref(ownerId).set({
        'items': {'${item.productId}': cartItemToCloud(item)},
        'updatedAt': _now(),
      }, SetOptions(merge: true)),
    );
  }

  Future<void> removeItem(String ownerId, int productId) {
    return settleWrite(
      _ref(ownerId).set({
        'items': {'$productId': FieldValue.delete()},
        'updatedAt': _now(),
      }, SetOptions(merge: true)),
    );
  }

  Future<String?> loadCoupon(String ownerId) async {
    final data = (await _ref(ownerId).get()).data();
    return data?['coupon'] as String?;
  }

  Future<void> saveCoupon(String ownerId, String? code) {
    return settleWrite(
      _ref(ownerId).set({
        'coupon': code ?? FieldValue.delete(),
        'updatedAt': _now(),
      }, SetOptions(merge: true)),
    );
  }

  Future<void> mergeIn(
    String ownerId,
    List<CartItem> guestItems,
    String? guestCoupon,
  ) {
    final ref = _ref(ownerId);
    return _db.runTransaction<void>((tx) async {
      final data = (await tx.get(ref)).data();
      final merged = mergeCartLines(_itemsFrom(data), guestItems);
      final coupon = (data?['coupon'] as String?) ?? guestCoupon;

      final doc = <String, dynamic>{
        'items': {for (final i in merged) '${i.productId}': cartItemToCloud(i)},
        'updatedAt': _now(),
      };
      if (coupon != null) doc['coupon'] = coupon;
      tx.set(ref, doc);
    });
  }

  List<CartItem> _itemsFrom(Map<String, dynamic>? data) {
    final raw = data?['items'];
    if (raw is! Map) return <CartItem>[];
    return [
      for (final e in raw.values)
        cartItemFromCloud(Map<String, dynamic>.from(e as Map)),
    ];
  }
}