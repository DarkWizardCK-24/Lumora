import 'dart:convert';

import '../models/entity.dart';
import 'record_store.dart';

/// All records of one type: kept in memory, written through to storage.
class Collection<T extends Entity> {
  Collection(this._name, this._fromJson, this._records, this._onChange);

  final String _name;
  final T Function(Json) _fromJson;
  final RecordStore _records;
  final void Function() _onChange;
  final Map<String, T> _items = {};

  Iterable<T> get all => _items.values;
  int get length => _items.length;

  T? operator [](String? id) => _items[id];

  String _key(String id) => '$_name/$id';

  void load(Map<String, String> raw) {
    for (final MapEntry(:key, :value) in raw.entries) {
      if (!key.startsWith('$_name/')) continue;
      final item = _fromJson(jsonDecode(value) as Json);
      _items[item.id] = item;
    }
  }

  Future<void> save(T item) => saveAll([item]);

  Future<void> saveAll(Iterable<T> items) {
    final entries = <String, String>{};
    for (final item in items) {
      _items[item.id] = item;
      entries[_key(item.id)] = jsonEncode(item.toJson());
    }
    _onChange();
    return _records.putAll(entries);
  }

  Future<void> delete(T item) => deleteAll([item]);

  Future<void> deleteAll(Iterable<T> items) {
    final ids = [for (final item in items) item.id];
    ids.forEach(_items.remove);
    _onChange();
    return _records.deleteAll(ids.map(_key));
  }
}
