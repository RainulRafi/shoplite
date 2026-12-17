import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/user_paths.dart';
import '../domain/address.dart';
import 'address_repository.dart';

class FirestoreAddressRepository implements AddressRepository {
  final FirebaseFirestore _db;

  FirestoreAddressRepository(this._db);

  DocumentReference<Map<String, dynamic>> _ref(String ownerId) =>
      userDoc(_db, ownerId).collection('data').doc('addresses');

  @override
  Future<List<Address>> loadAll(String ownerId) async {
    final snap = await _ref(ownerId).get();
    final list = _readItems(snap.data()).map(_fromMap).toList();

    list.sort((a, b) {
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
      final byTime = b.updatedAt.compareTo(a.updatedAt);
      if (byTime != 0) return byTime;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return list;
  }

  @override
  Future<int> insert(String ownerId, Address address) {
    final ref = _ref(ownerId);
    return _db.runTransaction<int>((tx) async {
      final data = (await tx.get(ref)).data();
      final items = _readItems(data);
      final id = _nextId(data);

      final makeDefault = address.isDefault || items.isEmpty;
      if (makeDefault) _clearDefault(items);

      items.add(_toMap(id, address, isDefault: makeDefault));
      tx.set(ref, {'nextId': id + 1, 'items': items});
      return id;
    });
  }

  @override
  Future<void> update(String ownerId, Address address) {
    final ref = _ref(ownerId);
    return _db.runTransaction<void>((tx) async {
      final data = (await tx.get(ref)).data();
      final items = _readItems(data);
      final index = _indexOf(items, address.id);
      if (index == -1) throw Exception('Address ${address.id} was not found');

      if (address.isDefault) _clearDefault(items);
      items[index] = _toMap(address.id!, address);
      _ensureDefault(items);
      tx.set(ref, {'nextId': _nextId(data), 'items': items});
    });
  }

  @override
  Future<void> delete(String ownerId, int id) {
    final ref = _ref(ownerId);
    return _db.runTransaction<void>((tx) async {
      final data = (await tx.get(ref)).data();
      final items = _readItems(data);
      final before = items.length;
      items.removeWhere((m) => (m['id'] as num).toInt() == id);
      if (items.length == before) return;

      _ensureDefault(items);
      tx.set(ref, {'nextId': _nextId(data), 'items': items});
    });
  }

  @override
  Future<void> setDefault(String ownerId, int id) {
    final ref = _ref(ownerId);
    return _db.runTransaction<void>((tx) async {
      final data = (await tx.get(ref)).data();
      final items = _readItems(data);
      final index = _indexOf(items, id);
      if (index == -1) throw Exception('Address $id was not found');

      _clearDefault(items);
      items[index]['isDefault'] = true;
      tx.set(ref, {'nextId': _nextId(data), 'items': items});
    });
  }

  int _nextId(Map<String, dynamic>? data) =>
      (data?['nextId'] as num?)?.toInt() ?? 1;

  int _indexOf(List<Map<String, dynamic>> items, int? id) =>
      items.indexWhere((m) => (m['id'] as num).toInt() == id);

  void _clearDefault(List<Map<String, dynamic>> items) {
    for (final item in items) {
      item['isDefault'] = false;
    }
  }

  void _ensureDefault(List<Map<String, dynamic>> items) {
    if (items.isEmpty || items.any((m) => m['isDefault'] == true)) return;

    var newest = items.first;
    for (final m in items) {
      final t = (m['updatedAt'] as num).toInt();
      final nt = (newest['updatedAt'] as num).toInt();
      final laterId = (m['id'] as num).toInt() > (newest['id'] as num).toInt();
      if (t > nt || (t == nt && laterId)) newest = m;
    }
    newest['isDefault'] = true;
  }

  List<Map<String, dynamic>> _readItems(Map<String, dynamic>? data) {
    final raw = data?['items'];
    if (raw is! List) return <Map<String, dynamic>>[];
    return [for (final e in raw) Map<String, dynamic>.from(e as Map)];
  }

  Map<String, dynamic> _toMap(int id, Address a, {bool? isDefault}) => {
    'id': id,
    'label': a.label.name,
    'fullName': a.fullName,
    'phone': a.phone,
    'division': a.division,
    'district': a.district,
    'area': a.area,
    'line1': a.line1,
    'postalCode': a.postalCode,
    'note': a.note,
    'isDefault': isDefault ?? a.isDefault,
    'updatedAt': a.updatedAt.millisecondsSinceEpoch,
  };

  Address _fromMap(Map<String, dynamic> m) {
    return Address(
      id: (m['id'] as num).toInt(),
      label: AddressLabel.fromName(m['label'] as String?),
      fullName: m['fullName'] as String,
      phone: m['phone'] as String,
      division: m['division'] as String,
      district: m['district'] as String,
      area: m['area'] as String,
      line1: m['line1'] as String,
      postalCode: m['postalCode'] as String?,
      note: m['note'] as String?,
      isDefault: m['isDefault'] == true,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (m['updatedAt'] as num).toInt(),
      ),
    );
  }
}
