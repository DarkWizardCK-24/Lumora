import 'dart:typed_data';

import 'package:lumora/core/data/record_store.dart';

class MemoryRecordStore implements RecordStore {
  final records = <String, String>{};
  final files = <String, Uint8List>{};

  @override
  Map<String, String> readAll() => {...records};

  @override
  Future<void> putAll(Map<String, String> entries) async =>
      records.addAll(entries);

  @override
  Future<void> deleteAll(Iterable<String> keys) async =>
      keys.toList().forEach(records.remove);

  @override
  Future<void> putBytes(String key, Uint8List bytes) async =>
      files[key] = bytes;

  @override
  Future<Uint8List?> readBytes(String key) async => files[key];

  @override
  Future<void> deleteBytes(Iterable<String> keys) async =>
      keys.toList().forEach(files.remove);

  @override
  Future<void> close() async {}
}

class MemoryStorage implements StorageEngine {
  final accounts = MemoryRecordStore();
  final vaults = <String, MemoryRecordStore>{};

  @override
  Future<RecordStore> openAccounts() async => accounts;

  @override
  Future<RecordStore> openVault(String accountId, List<int> key) async =>
      vaults.putIfAbsent(accountId, MemoryRecordStore.new);

  @override
  Future<void> deleteVault(String accountId) async => vaults.remove(accountId);
}
