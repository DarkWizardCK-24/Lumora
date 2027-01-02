import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/dates.dart';

/// Whether [goal] is planned for [day] while [target] runs.
bool isPlannedOn(DailyGoal goal, Target target, DateTime day) =>
    !day.isBefore(goal.from) &&
    !day.isAfter(target.due) &&
    goal.weekdays.contains(day.weekday);

/// How many times [goal] comes up until [target] is due.
int plannedCount(DailyGoal goal, Target target) {
  var count = 0;
  for (var d = goal.from; !d.isAfter(target.due); d = d.plusDays(1)) {
    if (goal.weekdays.contains(d.weekday)) count++;
  }
  return count;
}

extension DailyGoalService on LearningStore {
  List<DailyGoal> dailyGoalsOf(Target target) =>
      dailyGoals.all.where((g) => g.targetId == target.id).toList()
        ..sort((a, b) => a.from.compareTo(b.from));

  /// Practice planned for [day].
  List<DailyGoal> dailyGoalsOn(DateTime day) => [
    for (final goal in dailyGoals.all)
      if (targets[goal.targetId] case final target?
          when isPlannedOn(goal, target, day) &&
              (!target.isDone || goal.isDoneOn(day)))
        goal,
  ];

  Future<void> toggleDailyGoal(DailyGoal goal, DateTime day) {
    if (!goal.doneOn.remove(day.dayKey)) goal.doneOn.add(day.dayKey);
    return dailyGoals.save(goal);
  }

  /// Share of all planned practice of [target] that is done, or null without
  /// any.
  double? practiceProgressOf(Target target) {
    var planned = 0, done = 0;
    for (final goal in dailyGoals.all) {
      if (goal.targetId != target.id) continue;
      final count = plannedCount(goal, target);
      planned += count;
      done += goal.doneOn.length.clamp(0, count);
    }
    return planned == 0 ? null : done / planned;
  }
}
