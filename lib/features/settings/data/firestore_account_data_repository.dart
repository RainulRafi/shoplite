import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/user_paths.dart';
import 'account_data_repository.dart';

class FirestoreAccountDataRepository implements AccountDataRepository {
  final FirebaseFirestore _db;

  FirestoreAccountDataRepository(this._db);

  static const int _batchSize = 400;

  @override
  Future<void> eraseOwner(String ownerId) async {
    final uid = uidFromOwner(ownerId);
    final user = userDoc(_db, ownerId);

    final wishlist = await user.collection('wishlist').get();
    final orders = await _db
        .collection('orders')
        .where('ownerUid', isEqualTo: uid)
        .get();

    final refs = <DocumentReference<Map<String, dynamic>>>[
      for (final d in wishlist.docs) d.reference,
      for (final d in orders.docs) d.reference,
      for (final name in const ['addresses', 'profile', 'cart', 'counters'])
        user.collection('data').doc(name),
    ];

    for (var i = 0; i < refs.length; i += _batchSize) {
      final batch = _db.batch();
      for (final ref in refs.skip(i).take(_batchSize)) {
        batch.delete(ref);
      }
      await batch.commit().timeout(const Duration(seconds: 10));
    }
  }
}
