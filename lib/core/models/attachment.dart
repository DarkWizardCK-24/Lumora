import 'dart:convert';
import 'dart:typed_data';
import '../services/app_database.dart';
import '../utils/date_format.dart';

/// What an item hangs off.
class Parent {
  static const milestone = 'milestone';
  static const goal = 'goal';
  static const day = 'day';
}

class ChecklistItem {
  ChecklistItem({String? id, required this.parentType, required this.parentId, required this.text, this.done = false, this.position = 0, int? createdAt})
      : id = id ?? newId(),
        createdAt = createdAt ?? nowMs();
  final String id;
  final String parentType, parentId;
  String text;
  bool done;
  int position, createdAt;

  factory ChecklistItem.fromMap(Map<String, Object?> m) => ChecklistItem(
        id: m['id'] as String,
        parentType: m['parent_type'] as String,
        parentId: m['parent_id'] as String,
        text: m['text'] as String,
        done: (m['done'] as int) == 1,
        position: m['position'] as int,
        createdAt: m['created_at'] as int,
      );
  Map<String, Object?> toMap() => {
        'id': id,
        'parent_type': parentType,
        'parent_id': parentId,
        'text': text,
        'done': done ? 1 : 0,
        'position': position,
        'created_at': createdAt,
        'updated_at': nowMs(),
      };
}

/// kind: 'file' (any file), 'code' (a snippet written in the app) or 'note' (a link to a note).
class Attachment {
  Attachment({String? id, required this.parentType, required this.parentId, required this.kind, required this.name, this.language = '', this.size = 0, this.noteId, this.data, int? createdAt})
      : id = id ?? newId(),
        createdAt = createdAt ?? nowMs();
  final String id;
  final String parentType, parentId, kind;
  String name, language;
  int size, createdAt;
  String? noteId;
  Uint8List? data;

  bool get isNote => kind == 'note';
  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  /// Text of a code snippet or text file, or null for binary files.
  String? get text {
    final d = data;
    if (d == null) return null;
    try {
      return utf8.decode(d);
    } catch (_) {
      return null;
    }
  }

  factory Attachment.fromMap(Map<String, Object?> m) => Attachment(
        id: m['id'] as String,
        parentType: m['parent_type'] as String,
        parentId: m['parent_id'] as String,
        kind: m['kind'] as String,
        name: m['name'] as String,
        language: m['language'] as String,
        size: m['size'] as int,
        noteId: m['note_id'] as String?,
        data: m['data'] as Uint8List?,
        createdAt: m['created_at'] as int,
      );
  Map<String, Object?> toMap() => {
        'id': id,
        'parent_type': parentType,
        'parent_id': parentId,
        'kind': kind,
        'name': name,
        'language': language,
        'size': size,
        'note_id': noteId,
        'data': data,
        'created_at': createdAt,
        'updated_at': nowMs(),
      };
}
