import 'account_data_repository.dart';


class CompositeAccountDataRepository implements AccountDataRepository {
  final List<AccountDataRepository> _parts;

  CompositeAccountDataRepository(this._parts);

  @override
  Future<void> eraseOwner(String ownerId) async {
    for (final part in _parts) {
      await part.eraseOwner(ownerId);
    }
  }
}