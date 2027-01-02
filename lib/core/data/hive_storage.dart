import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path_provider/path_provider.dart';

import 'record_store.dart';

/// Hive storage: files on phones and desktops, IndexedDB in the browser.
class HiveStorage implements StorageEngine {
  HiveStorage._();

  /// Uses whatever folder the test gave to [Hive].
  @visibleForTesting
  HiveStorage.forTesting();

  static Future<HiveStorage> open() async {
    if (!kIsWeb) {
      final folder = await getApplicationSupportDirectory();
      Hive.init('${folder.path}/vault');
    }
    return HiveStorage._();
  }

  static String _records(String id) => 'lumora_$id';
  static String _files(String id) => 'lumora_files_$id';

  @override
  Future<RecordStore> openAccounts() async =>
      _HiveRecordStore(await Hive.openBox<String>('lumora_accounts'), null);

  @override
  Future<RecordStore> openVault(String accountId, List<int> key) async {
    final cipher = HiveAesCipher(key);
    return _HiveRecordStore(
      await Hive.openBox<String>(_records(accountId), encryptionCipher: cipher),
      await Hive.openLazyBox<Uint8List>(
        _files(accountId),
        encryptionCipher: cipher,
      ),
    );
  }

  @override
  Future<void> deleteVault(String accountId) async {
    await Hive.deleteBoxFromDisk(_records(accountId));
    await Hive.deleteBoxFromDisk(_files(accountId));
  }
}

class _HiveRecordStore implements RecordStore {
  _HiveRecordStore(this._box, this._fileBox);

  final Box<String> _box;
  final LazyBox<Uint8List>? _fileBox;

  @override
  Map<String, String> readAll() => {
    for (final key in _box.keys) key as String: _box.get(key)!,
  };

  @override
  Future<void> putAll(Map<String, String> entries) => _box.putAll(entries);

  @override
  Future<void> deleteAll(Iterable<String> keys) => _box.deleteAll(keys);

  @override
  Future<void> putBytes(String key, Uint8List bytes) =>
      _fileBox!.put(key, bytes);

  @override
  Future<Uint8List?> readBytes(String key) async => _fileBox!.get(key);

  @override
  Future<void> deleteBytes(Iterable<String> keys) => _fileBox!.deleteAll(keys);

  @override
  Future<void> close() async {
    await _box.close();
    await _fileBox?.close();
  }
}
