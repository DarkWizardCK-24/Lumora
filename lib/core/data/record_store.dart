import 'dart:typed_data';

/// A key-value store for one box of records.
abstract interface class RecordStore {
  Map<String, String> readAll();

  Future<void> putAll(Map<String, String> entries);

  Future<void> deleteAll(Iterable<String> keys);

  Future<void> putBytes(String key, Uint8List bytes);

  Future<Uint8List?> readBytes(String key);

  Future<void> deleteBytes(Iterable<String> keys);

  Future<void> close();
}

/// Opens the stores the app needs. Tests use an in-memory engine.
abstract interface class StorageEngine {
  /// Account records: no learning data, only what is needed to sign in.
  Future<RecordStore> openAccounts();

  /// The encrypted data of one account.
  Future<RecordStore> openVault(String accountId, List<int> key);

  Future<void> deleteVault(String accountId);
}
