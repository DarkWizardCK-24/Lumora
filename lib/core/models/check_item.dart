import '../utils/ids.dart';
import 'entity.dart';

/// One step of a checklist.
class CheckItem {
  CheckItem({String? id, required this.text, this.done = false})
    : id = id ?? newId();

  factory CheckItem.fromJson(Json j) =>
      CheckItem(id: j['id'], text: j['text'], done: j['done'] ?? false);

  final String id;
  String text;
  bool done;

  Json toJson() => {'id': id, 'text': text, 'done': done};

  static List<CheckItem> listFrom(Object? json) => [
    for (final item in (json as List? ?? const []))
      CheckItem.fromJson(Json.from(item as Map)),
  ];
}

extension ChecklistMath on List<CheckItem> {
  int get doneCount => where((i) => i.done).length;

  double get fraction => isEmpty ? 0 : doneCount / length;

  List<Json> toJsonList() => [for (final i in this) i.toJson()];
}

/// An entity that carries its own checklist.
abstract interface class HasChecklist implements Entity {
  List<CheckItem> get checklist;
}
