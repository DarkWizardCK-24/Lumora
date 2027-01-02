import '../utils/dates.dart';
import '../utils/ids.dart';
import 'check_item.dart';
import 'entity.dart';

/// The checklist of one calendar day. Its id is the day key.
class DayChecklist implements HasChecklist {
  DayChecklist({required this.id, List<CheckItem>? checklist})
    : checklist = checklist ?? [];

  factory DayChecklist.fromJson(Json j) =>
      DayChecklist(id: j['id'], checklist: CheckItem.listFrom(j['checklist']));

  @override
  final String id;
  @override
  final List<CheckItem> checklist;

  @override
  Json toJson() => {'id': id, 'checklist': checklist.toJsonList()};
}

/// Study time that was not booked in advance.
class StudyLog implements Entity {
  StudyLog({
    String? id,
    required this.title,
    required this.date,
    required this.minutes,
    this.targetId,
  }) : id = id ?? newId();

  factory StudyLog.fromJson(Json j) => StudyLog(
    id: j['id'],
    title: j['title'],
    date: parseDay(j['date']),
    minutes: j['minutes'],
    targetId: j['targetId'],
  );

  @override
  final String id;
  final String title;
  final DateTime date;
  final int minutes;
  final String? targetId;

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'date': date.dayKey,
    'minutes': minutes,
    'targetId': targetId,
  };
}

/// Written reflection on a week. Its id is the day key of that Monday.
class WeeklyReview implements Entity {
  WeeklyReview({required this.id, this.wins = '', this.improve = ''});

  factory WeeklyReview.fromJson(Json j) => WeeklyReview(
    id: j['id'],
    wins: j['wins'] ?? '',
    improve: j['improve'] ?? '',
  );

  @override
  final String id;
  String wins;
  String improve;

  @override
  Json toJson() => {'id': id, 'wins': wins, 'improve': improve};
}
