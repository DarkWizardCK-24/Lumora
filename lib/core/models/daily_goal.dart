import '../utils/dates.dart';
import '../utils/ids.dart';
import 'entity.dart';

/// A small target for a day, inside a bigger [Target].
///
/// It either belongs to one [date], or repeats on [weekdays] from [from] until
/// the target is due.
class DailyGoal implements Entity {
  DailyGoal({
    String? id,
    required this.targetId,
    required this.title,
    required this.from,
    this.date,
    List<int>? weekdays,
    Set<String>? doneOn,
  }) : id = id ?? newId(),
       weekdays = weekdays ?? [1, 2, 3, 4, 5, 6, 7],
       doneOn = doneOn ?? {};

  factory DailyGoal.fromJson(Json j) => DailyGoal(
    id: j['id'],
    targetId: j['targetId'],
    title: j['title'],
    from: parseDay(j['from']),
    date: j['date'] == null ? null : parseDay(j['date']),
    weekdays: (j['weekdays'] as List?)?.cast<int>().toList(),
    doneOn: (j['doneOn'] as List?)?.cast<String>().toSet(),
  );

  @override
  final String id;
  final String targetId;
  String title;

  /// First day of a repeating goal.
  DateTime from;

  /// Set for a goal that belongs to a single day.
  DateTime? date;

  /// Days of the week it repeats on: 1 is Monday, 7 is Sunday.
  List<int> weekdays;

  /// Day keys on which it was ticked.
  final Set<String> doneOn;

  bool get repeats => date == null;

  bool isDoneOn(DateTime day) =>
      repeats ? doneOn.contains(day.dayKey) : doneOn.isNotEmpty;

  @override
  Json toJson() => {
    'id': id,
    'targetId': targetId,
    'title': title,
    'from': from.dayKey,
    'date': date?.dayKey,
    'weekdays': weekdays,
    'doneOn': doneOn.toList(),
  };
}
