import 'package:cloud_firestore/cloud_firestore.dart';

const String _ownerPrefix = 'user:';

String uidFromOwner(String ownerId) {
  if (!ownerId.startsWith(_ownerPrefix) ||
      ownerId.length == _ownerPrefix.length) {
    throw FormatException(
      'Only signed-in owners are stored in Firestore',
      ownerId,
    );
  }
  return ownerId.substring(_ownerPrefix.length);
}

DocumentReference<Map<String, dynamic>> userDoc(
  FirebaseFirestore db,
  String ownerId,
) => db.collection('users').doc(uidFromOwner(ownerId));
