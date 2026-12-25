import '../../../core/money/money.dart';
import '../domain/cart_item.dart';

// CartItem <-> Firestore-এর map। SQLite-এর cart_item_mapping.dart-এর ঠিক সমান্তরাল।
Map<String, dynamic> cartItemToCloud(CartItem item) => {
  'productId': item.productId,
  'title': item.title,
  'brand': item.brand,
  'thumbnail': item.thumbnail,
  'listPriceCents': item.listPrice.cents,
  'unitPriceCents': item.unitPrice.cents,
  'discountPercent': item.discountPercent,
  'quantity': item.quantity,
  'maxQuantity': item.maxQuantity,
  'addedAt': item.addedAt.millisecondsSinceEpoch,
};

CartItem cartItemFromCloud(Map<String, dynamic> m) {
  return CartItem(
    productId: (m['productId'] as num).toInt(),
    title: m['title'] as String,
    brand: m['brand'] as String?,
    thumbnail: m['thumbnail'] as String,
    listPrice: Money((m['listPriceCents'] as num).toInt()),
    unitPrice: Money((m['unitPriceCents'] as num).toInt()),
    discountPercent: (m['discountPercent'] as num).toDouble(),
    quantity: (m['quantity'] as num).toInt(),
    maxQuantity: (m['maxQuantity'] as num).toInt(),
    addedAt: DateTime.fromMillisecondsSinceEpoch((m['addedAt'] as num).toInt()),
  );
}
