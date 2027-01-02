import '../utils/clock.dart';
import '../utils/dates.dart';
import '../utils/ids.dart';
import 'check_item.dart';
import 'entity.dart';

/// A small part of a target that fits into one day.
///
/// Its checklist is stored here. Its files and code are attachments owned by
/// [id], and its written note is the [Note] with the same topic id.
class Topic implements HasChecklist {
  Topic({
    String? id,
    required this.targetId,
    required this.title,
    required this.day,
    this.order = 0,
    this.doneAt,
    List<CheckItem>? checklist,
  }) : id = id ?? newId(),
       checklist = checklist ?? [];

  factory Topic.fromJson(Json j) => Topic(
    id: j['id'],
    targetId: j['targetId'],
    title: j['title'],
    day: parseDay(j['day']),
    order: j['order'] ?? 0,
    doneAt: dateOrNull(j['doneAt']),
    checklist: CheckItem.listFrom(j['checklist']),
  );

  @override
  final String id;
  final String targetId;
  String title;

  /// The day it is planned for.
  DateTime day;

  /// Position among the topics of the same day.
  int order;
  DateTime? doneAt;
  @override
  final List<CheckItem> checklist;

  bool get isDone => doneAt != null;

  /// Planned for an earlier day and still open.
  bool get isLate => !isDone && day.isBefore(Clock.today());

  /// The day it appears on: when it was covered, or else when it is planned.
  DateTime get shownOn => switch (doneAt) {
    final done? => DateTime(done.year, done.month, done.day),
    null => day,
  };

  double get progress => isDone ? 1 : checklist.fraction;

  @override
  Json toJson() => {
    'id': id,
    'targetId': targetId,
    'title': title,
    'day': day.dayKey,
    'order': order,
    'doneAt': doneAt?.toIso8601String(),
    'checklist': checklist.toJsonList(),
  };
}
