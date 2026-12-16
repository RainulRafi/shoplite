import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/settle_write.dart';
import '../../../core/firestore/user_paths.dart';
import '../domain/profile_data.dart';
import 'profile_repository.dart';

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _db;

  FirestoreProfileRepository(this._db);

  DocumentReference<Map<String, dynamic>> _ref(String ownerId) =>
      userDoc(_db, ownerId).collection('data').doc('profile');

  @override
  Future<ProfileOverride?> load(String ownerId) async {
    final m = (await _ref(ownerId).get()).data();
    if (m == null) return null;
    return ProfileOverride(
      firstName: m['firstName'] as String? ?? '',
      lastName: m['lastName'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
    );
  }

  @override
  Future<void> save(String ownerId, ProfileOverride override) {
    return settleWrite(
      _ref(ownerId).set({
        'firstName': override.firstName,
        'lastName': override.lastName,
        'phone': override.phone,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }
}
