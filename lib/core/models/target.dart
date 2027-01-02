import '../utils/dates.dart';
import '../utils/ids.dart';
import 'check_item.dart';
import 'entity.dart';

/// A learning goal with a finish date.
class Target implements HasChecklist {
  Target({
    String? id,
    required this.title,
    this.why = '',
    required this.start,
    required this.due,
    this.goalHours = 0,
    this.colorIndex = 0,
    this.doneAt,
    List<CheckItem>? checklist,
  }) : id = id ?? newId(),
       checklist = checklist ?? [];

  factory Target.fromJson(Json j) => Target(
    id: j['id'],
    title: j['title'],
    why: j['why'] ?? '',
    start: parseDay(j['start']),
    due: parseDay(j['due']),
    goalHours: j['goalHours'] ?? 0,
    colorIndex: j['colorIndex'] ?? 0,
    doneAt: dateOrNull(j['doneAt']),
    checklist: CheckItem.listFrom(j['checklist']),
  );

  @override
  final String id;
  String title;
  String why;
  DateTime start;
  DateTime due;

  /// Study hours to reach. Zero means hours do not count towards progress.
  int goalHours;
  int colorIndex;
  DateTime? doneAt;
  @override
  final List<CheckItem> checklist;

  bool get isDone => doneAt != null;

  bool runsOn(DateTime day) => !day.isBefore(start) && !day.isAfter(due);

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'why': why,
    'start': start.dayKey,
    'due': due.dayKey,
    'goalHours': goalHours,
    'colorIndex': colorIndex,
    'doneAt': doneAt?.toIso8601String(),
    'checklist': checklist.toJsonList(),
  };
}

/// A checkpoint inside a [Target].
class Milestone implements HasChecklist {
  Milestone({
    String? id,
    required this.targetId,
    required this.title,
    required this.due,
    this.doneAt,
    List<CheckItem>? checklist,
  }) : id = id ?? newId(),
       checklist = checklist ?? [];

  factory Milestone.fromJson(Json j) => Milestone(
    id: j['id'],
    targetId: j['targetId'],
    title: j['title'],
    due: parseDay(j['due']),
    doneAt: dateOrNull(j['doneAt']),
    checklist: CheckItem.listFrom(j['checklist']),
  );

  @override
  final String id;
  final String targetId;
  String title;
  DateTime due;
  DateTime? doneAt;
  @override
  final List<CheckItem> checklist;

  bool get isDone => doneAt != null;

  double get progress => isDone ? 1 : checklist.fraction;

  @override
  Json toJson() => {
    'id': id,
    'targetId': targetId,
    'title': title,
    'due': due.dayKey,
    'doneAt': doneAt?.toIso8601String(),
    'checklist': checklist.toJsonList(),
  };
}
