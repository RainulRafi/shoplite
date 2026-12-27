import '../../../core/money/money.dart';
import '../domain/delivery_method.dart';
import '../domain/order.dart';
import '../domain/payment.dart';
import 'order_repository.dart';

// ============================================
// Order <-> Firestore-এর map। SQLite-এর _orderRow ও _orderFromRow-এর সমান্তরাল।
// ownerUid আর seq (user-ভিত্তিক সংখ্যার id) শুধু Firestore-এ আছে: ownerUid দিয়ে user-এর order
// খোঁজা ও rules-এ মালিকানা যাচাই হয়, seq-ই app-এ Order.id।
// ============================================
Map<String, dynamic> orderToCloud(
  PlaceOrderRequest r, {
  required String uid,
  required int id,
  required String number,
}) {
  final t = r.totals;
  final a = r.address;

  return {
    'ownerUid': uid,
    'seq': id,
    'orderNumber': number,
    'placedAt': r.placedAt.millisecondsSinceEpoch,
    'deliveryMethod': r.deliveryMethod.name,
    'paymentMethod': r.paymentMethod.name,
    'paymentStatus': r.paymentStatus.name,
    'listTotalCents': t.listTotal.cents,
    'itemDiscountCents': t.itemDiscount.cents,
    'subtotalCents': t.subtotal.cents,
    'couponCode': t.couponCode,
    'couponDiscountCents': t.couponDiscount.cents,
    'shippingCents': t.shipping.cents,
    'totalCents': t.total.cents,
    'address': {
      'label': a.label,
      'fullName': a.fullName,
      'phone': a.phone,
      'division': a.division,
      'district': a.district,
      'area': a.area,
      'line1': a.line1,
      'postalCode': a.postalCode,
      'note': a.note,
    },
    'items': [
      for (final i in r.items)
        {
          'productId': i.productId,
          'title': i.title,
          'brand': i.brand,
          'thumbnail': i.thumbnail,
          'listPriceCents': i.listPrice.cents,
          'unitPriceCents': i.unitPrice.cents,
          'discountPercent': i.discountPercent,
          'quantity': i.quantity,
        },
    ],
    'cancelledAt': null,
  };
}

Order orderFromCloud(Map<String, dynamic> m) {
  final address = Map<String, dynamic>.from(m['address'] as Map);
  final cancelled = m['cancelledAt'] as num?;

  return Order(
    id: (m['seq'] as num).toInt(),
    orderNumber: m['orderNumber'] as String,
    placedAt: DateTime.fromMillisecondsSinceEpoch(
      (m['placedAt'] as num).toInt(),
    ),
    items: [
      for (final e in (m['items'] as List))
        _itemFromCloud(Map<String, dynamic>.from(e as Map)),
    ],
    address: OrderAddress(
      label: address['label'] as String,
      fullName: address['fullName'] as String,
      phone: address['phone'] as String,
      division: address['division'] as String,
      district: address['district'] as String,
      area: address['area'] as String,
      line1: address['line1'] as String,
      postalCode: address['postalCode'] as String?,
      note: address['note'] as String?,
    ),
    deliveryMethod: DeliveryMethod.fromName(m['deliveryMethod'] as String?),
    paymentMethod: PaymentMethod.fromName(m['paymentMethod'] as String?),
    paymentStatus: PaymentStatus.fromName(m['paymentStatus'] as String?),
    listTotal: Money((m['listTotalCents'] as num).toInt()),
    itemDiscount: Money((m['itemDiscountCents'] as num).toInt()),
    subtotal: Money((m['subtotalCents'] as num).toInt()),
    couponCode: m['couponCode'] as String?,
    couponDiscount: Money((m['couponDiscountCents'] as num).toInt()),
    shipping: Money((m['shippingCents'] as num).toInt()),
    total: Money((m['totalCents'] as num).toInt()),
    cancelledAt: cancelled == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(cancelled.toInt()),
  );
}

OrderItem _itemFromCloud(Map<String, dynamic> m) {
  return OrderItem(
    productId: (m['productId'] as num).toInt(),
    title: m['title'] as String,
    brand: m['brand'] as String?,
    thumbnail: m['thumbnail'] as String,
    listPrice: Money((m['listPriceCents'] as num).toInt()),
    unitPrice: Money((m['unitPriceCents'] as num).toInt()),
    discountPercent: (m['discountPercent'] as num).toDouble(),
    quantity: (m['quantity'] as num).toInt(),
  );
}
