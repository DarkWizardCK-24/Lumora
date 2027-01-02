import '../utils/dates.dart';
import '../utils/ids.dart';
import 'entity.dart';

/// Practice that repeats inside a [Target], on [weekdays] from [from] until
/// the target is due.
class DailyGoal implements Entity {
  DailyGoal({
    String? id,
    required this.targetId,
    required this.title,
    required this.from,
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
    weekdays: (j['weekdays'] as List?)?.cast<int>().toList(),
    doneOn: (j['doneOn'] as List?)?.cast<String>().toSet(),
  );

  @override
  final String id;
  final String targetId;
  String title;
  final DateTime from;

  /// Days of the week it repeats on: 1 is Monday, 7 is Sunday.
  List<int> weekdays;

  /// Day keys on which it was ticked.
  final Set<String> doneOn;

  bool isDoneOn(DateTime day) => doneOn.contains(day.dayKey);

  @override
  Json toJson() => {
    'id': id,
    'targetId': targetId,
    'title': title,
    'from': from.dayKey,
    'weekdays': weekdays,
    'doneOn': doneOn.toList(),
  };
}
