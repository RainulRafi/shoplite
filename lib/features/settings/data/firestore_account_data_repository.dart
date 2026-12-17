import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/user_paths.dart';
import 'account_data_repository.dart';

class FirestoreAccountDataRepository implements AccountDataRepository {
  final FirebaseFirestore _db;

  FirestoreAccountDataRepository(this._db);

  static const int _batchSize = 400;

  @override
  Future<void> eraseOwner(String ownerId) async {
    final user = userDoc(_db, ownerId);

    final wishlist = await user.collection('wishlist').get();
    final refs = <DocumentReference<Map<String, dynamic>>>[
      for (final d in wishlist.docs) d.reference,
      user.collection('data').doc('addresses'),
      user.collection('data').doc('profile'),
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
