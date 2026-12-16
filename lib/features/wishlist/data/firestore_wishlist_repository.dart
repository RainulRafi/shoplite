import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/settle_write.dart';
import '../../../core/firestore/user_paths.dart';
import '../../../core/money/money.dart';
import '../domain/wishlist_item.dart';
import 'wishlist_repository.dart';

class FirestoreWishlistRepository implements WishlistRepository {
  final FirebaseFirestore _db;

  FirestoreWishlistRepository(this._db);

  CollectionReference<Map<String, dynamic>> _col(String ownerId) =>
      userDoc(_db, ownerId).collection('wishlist');

  @override
  Future<List<WishlistItem>> loadAll(String ownerId) async {
    final snap = await _col(ownerId).orderBy('addedAt', descending: true).get();
    return snap.docs.map((d) => _fromMap(d.data())).toList();
  }

  @override
  Future<void> add(String ownerId, WishlistItem item) {
    return settleWrite(
      _col(ownerId).doc('${item.productId}').set(_toMap(item)),
    );
  }

  @override
  Future<void> remove(String ownerId, int productId) {
    return settleWrite(_col(ownerId).doc('$productId').delete());
  }

  Map<String, dynamic> _toMap(WishlistItem item) => {
    'productId': item.productId,
    'title': item.title,
    'brand': item.brand,
    'thumbnail': item.thumbnail,
    'listPriceCents': item.listPrice.cents,
    'unitPriceCents': item.unitPrice.cents,
    'discountPercent': item.discountPercent,
    'addedAt': item.addedAt.millisecondsSinceEpoch,
  };

  WishlistItem _fromMap(Map<String, dynamic> m) {
    return WishlistItem(
      productId: (m['productId'] as num).toInt(),
      title: m['title'] as String,
      brand: m['brand'] as String?,
      thumbnail: m['thumbnail'] as String,
      listPrice: Money((m['listPriceCents'] as num).toInt()),
      unitPrice: Money((m['unitPriceCents'] as num).toInt()),
      discountPercent: (m['discountPercent'] as num).toDouble(),
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        (m['addedAt'] as num).toInt(),
      ),
    );
  }
}
