import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';

/// Whether [goal] is planned for [day] while [target] runs.
bool isPlannedOn(DailyGoal goal, Target target, DateTime day) {
  final date = goal.date;
  if (date != null) return date.isSameDay(day);
  return !day.isBefore(goal.from) &&
      !day.isAfter(target.due) &&
      goal.weekdays.contains(day.weekday);
}

/// How many times [goal] comes up until [target] is due.
int plannedCount(DailyGoal goal, Target target) {
  if (!goal.repeats) return 1;
  var count = 0;
  for (var d = goal.from; !d.isAfter(target.due); d = d.plusDays(1)) {
    if (goal.weekdays.contains(d.weekday)) count++;
  }
  return count;
}

/// Spreads [titles] over the days from [first] to [last], in order.
///
/// Fewer titles than days leaves even gaps, more puts several on a day.
List<({String title, DateTime day})> spreadOverDays(
  List<String> titles,
  DateTime first,
  DateTime last,
) {
  final days = first.daysUntil(last) + 1;
  return [
    for (final (i, title) in titles.indexed)
      (title: title, day: first.plusDays(i * days ~/ titles.length)),
  ];
}

extension DailyGoalService on LearningStore {
  List<DailyGoal> dailyGoalsOf(Target target) =>
      dailyGoals.all.where((g) => g.targetId == target.id).toList()
        ..sort((a, b) {
          if (a.repeats != b.repeats) return a.repeats ? -1 : 1;
          return (a.date ?? a.from).compareTo(b.date ?? b.from);
        });

  /// Daily targets planned for exactly [day].
  List<DailyGoal> dailyGoalsOn(DateTime day) => [
    for (final goal in dailyGoals.all)
      if (targets[goal.targetId] case final target?
          when isPlannedOn(goal, target, day) &&
              (!target.isDone || goal.isDoneOn(day)))
        goal,
  ];

  /// What to show on [day]: its own goals and, today, missed single-day ones.
  List<DailyGoal> dailyGoalsToDo(DateTime day) => [
    if (day.isSameDay(Clock.today()))
      for (final goal in dailyGoals.all)
        if (goal.date != null &&
            goal.date!.isBefore(day) &&
            goal.doneOn.isEmpty &&
            !(targets[goal.targetId]?.isDone ?? true))
          goal,
    ...dailyGoalsOn(day),
  ];

  Future<void> toggleDailyGoal(DailyGoal goal, DateTime day) {
    if (goal.isDoneOn(day)) {
      goal.repeats ? goal.doneOn.remove(day.dayKey) : goal.doneOn.clear();
    } else {
      goal.doneOn.add(day.dayKey);
    }
    return dailyGoals.save(goal);
  }

  /// Share of all daily targets of [target] that are done, or null without any.
  double? dailyProgressOf(Target target) {
    var planned = 0, done = 0;
    for (final goal in dailyGoals.all) {
      if (goal.targetId != target.id) continue;
      final count = plannedCount(goal, target);
      planned += count;
      done += goal.doneOn.length.clamp(0, count);
    }
    return planned == 0 ? null : done / planned;
  }

  /// Everything to tick on [day]: sessions, daily targets and tasks.
  ({int done, int total}) ticksOn(DateTime day) {
    final sessions = bookingsOn(day).where((b) => !b.isSkipped);
    final goals = dailyGoalsOn(day);
    final due = tasks.all.where((t) => t.due?.isSameDay(day) ?? false);
    return (
      done:
          sessions.where((b) => b.isDone).length +
          goals.where((g) => g.isDoneOn(day)).length +
          due.where((t) => t.isDone).length,
      total: sessions.length + goals.length + due.length,
    );
  }
}
