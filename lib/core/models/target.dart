import '../utils/dates.dart';
import '../utils/ids.dart';
import 'check_item.dart';
import 'entity.dart';

/// Something big to learn, with a finish date. It is covered topic by topic.
class Target implements HasChecklist {
  Target({
    String? id,
    required this.title,
    this.why = '',
    required this.start,
    required this.due,
    this.goalHours = 0,
    this.topicsPerDay = 1,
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
    topicsPerDay: j['topicsPerDay'] ?? 1,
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

  /// How many topics to plan a day. Zero spreads them evenly until [due].
  int topicsPerDay;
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
    'topicsPerDay': topicsPerDay,
    'colorIndex': colorIndex,
    'doneAt': doneAt?.toIso8601String(),
    'checklist': checklist.toJsonList(),
  };
}
