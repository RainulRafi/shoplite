import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../core/firestore/user_paths.dart';
import '../domain/order.dart';
import '../domain/order_lifecycle.dart';
import 'order_cloud_mapping.dart';
import 'order_repository.dart';

class FirestoreOrderRepository implements OrderRepository {
  final FirebaseFirestore _db;

  FirestoreOrderRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  String _docId(String key) => key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  @override
  Future<List<Order>> loadAll(String ownerId) async {
    final uid = uidFromOwner(ownerId);

    final snap = await _orders.where('ownerUid', isEqualTo: uid).get();
    final list = snap.docs.map((d) => orderFromCloud(d.data())).toList();
    list.sort((a, b) {
      final byTime = b.placedAt.compareTo(a.placedAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
    return list;
  }

  @override
  Future<Order?> load(String ownerId, int id) async {
    final snap = await _byOwnerAndSeq(ownerId, id);
    if (snap.docs.isEmpty) return null;
    return orderFromCloud(snap.docs.first.data());
  }

  @override
  Future<PlacedOrder> place(PlaceOrderRequest request) async {
    if (request.items.isEmpty) {
      throw ArgumentError('An order needs at least one item');
    }

    final uid = uidFromOwner(request.ownerId);
    final user = userDoc(_db, request.ownerId);
    final orderRef = _orders.doc(_docId(request.idempotencyKey));
    final cartRef = user.collection('data').doc('cart');
    final counterRef = user.collection('data').doc('counters');

    return _db.runTransaction<PlacedOrder>((tx) async {
      final existing = await tx.get(orderRef);
      if (existing.exists) {
        final data = existing.data()!;
        if (data['ownerUid'] != uid) {
          throw Exception('This order key belongs to someone else');
        }
        return PlacedOrder(order: orderFromCloud(data), alreadyExisted: true);
      }

      final counter = (await tx.get(counterRef)).data();
      final id = ((counter?['orderSeq'] as num?)?.toInt() ?? 0) + 1;

      final data = orderToCloud(
        request,
        uid: uid,
        id: id,
        number: _orderNumber(request.placedAt, request.idempotencyKey),
      );

      tx.set(orderRef, data);
      tx.set(counterRef, {'orderSeq': id}, SetOptions(merge: true));
      tx.delete(cartRef);

      return PlacedOrder(order: orderFromCloud(data), alreadyExisted: false);
    });
  }

  @override
  Future<bool> cancel(String ownerId, int orderId, DateTime now) async {
    final snap = await _byOwnerAndSeq(ownerId, orderId);
    if (snap.docs.isEmpty) return false;
    final ref = snap.docs.first.reference;

    return _db.runTransaction<bool>((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null || data['cancelledAt'] != null) return false;

      if (!OrderLifecycle.canCancel(orderFromCloud(data), now)) return false;

      tx.update(ref, {'cancelledAt': now.millisecondsSinceEpoch});
      return true;
    });
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _byOwnerAndSeq(
    String ownerId,
    int id,
  ) {
    return _orders
        .where('ownerUid', isEqualTo: uidFromOwner(ownerId))
        .where('seq', isEqualTo: id)
        .limit(1)
        .get();
  }

  String _orderNumber(DateTime at, String key) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'SL-${at.year}${two(at.month)}${two(at.day)}-${_shortCode(key)}';
  }

  // FNV-1a hash, তারপর ৩৬-ভিত্তিক ৪ অক্ষর (৩৬^৪ = ১৬,৭৯,৬১৬ সম্ভাবনা)।
  String _shortCode(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return (hash % 1679616).toRadixString(36).toUpperCase().padLeft(4, '0');
  }
}
