import 'package:flutter/foundation.dart';

import '../domain/cart_item.dart';
import 'cart_repository.dart';
import 'firestore_cart_store.dart';

class RoutingCartRepository implements CartRepository {
  final CartRepository _local;
  final FirestoreCartStore _cloud;

  RoutingCartRepository({
    required CartRepository local,
    required FirestoreCartStore cloud,
  }) : _local = local,
       _cloud = cloud;

  Future<void> _mergeQueue = Future<void>.value();

  bool _isGuest(String ownerId) => ownerId == guestOwner;

  @override
  Future<List<CartItem>> loadItems(String ownerId) async {
    if (_isGuest(ownerId)) return _local.loadItems(ownerId);

    try {
      await mergeGuestInto(ownerId);
    } on Exception catch (e) {
      if (kDebugMode) debugPrint('Guest cart merge will be retried: $e');
    }
    return _cloud.loadItems(ownerId);
  }

  @override
  Future<void> saveItem(String ownerId, CartItem item) => _isGuest(ownerId)
      ? _local.saveItem(ownerId, item)
      : _cloud.saveItem(ownerId, item);

  @override
  Future<void> removeItem(String ownerId, int productId) => _isGuest(ownerId)
      ? _local.removeItem(ownerId, productId)
      : _cloud.removeItem(ownerId, productId);

  @override
  Future<String?> loadCoupon(String ownerId) => _isGuest(ownerId)
      ? _local.loadCoupon(ownerId)
      : _cloud.loadCoupon(ownerId);

  @override
  Future<void> saveCoupon(String ownerId, String? code) => _isGuest(ownerId)
      ? _local.saveCoupon(ownerId, code)
      : _cloud.saveCoupon(ownerId, code);

  @override
  Future<void> mergeGuestInto(String userOwnerId) {
    final run = _mergeQueue.catchError((_) {}).then((_) => _merge(userOwnerId));
    _mergeQueue = run;
    return run;
  }

  Future<void> _merge(String userOwnerId) async {
    final guestItems = await _local.loadItems(guestOwner);
    final guestCoupon = await _local.loadCoupon(guestOwner);
    if (guestItems.isEmpty && guestCoupon == null) return;

    await _cloud.mergeIn(userOwnerId, guestItems, guestCoupon);

    for (final item in guestItems) {
      await _local.removeItem(guestOwner, item.productId);
    }
    await _local.saveCoupon(guestOwner, null);
  }
}
