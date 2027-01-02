import '../utils/ids.dart';
import 'entity.dart';

enum AttachmentKind { file, code, note }

/// A file, program or linked note that belongs to a target, milestone or day.
class Attachment implements Entity {
  Attachment({
    String? id,
    required this.ownerId,
    required this.kind,
    required this.name,
    this.size = 0,
    this.language = '',
    this.code = '',
    this.noteId,
  }) : id = id ?? newId();

  factory Attachment.fromJson(Json j) => Attachment(
    id: j['id'],
    ownerId: j['ownerId'],
    kind: enumByName(AttachmentKind.values, j['kind'], AttachmentKind.file),
    name: j['name'],
    size: j['size'] ?? 0,
    language: j['language'] ?? '',
    code: j['code'] ?? '',
    noteId: j['noteId'],
  );

  /// Largest file that can be attached.
  static const maxBytes = 8 * 1024 * 1024;

  @override
  final String id;
  final String ownerId;
  final AttachmentKind kind;
  String name;
  final int size;
  String language;
  String code;
  final String? noteId;

  @override
  Json toJson() => {
    'id': id,
    'ownerId': ownerId,
    'kind': kind.name,
    'name': name,
    'size': size,
    'language': language,
    'code': code,
    'noteId': noteId,
  };
}
