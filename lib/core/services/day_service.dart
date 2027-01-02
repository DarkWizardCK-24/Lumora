import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';
import 'daily_goal_service.dart';
import 'topic_service.dart';

enum DayStatus {
  none(''),
  done('All done'),
  partial('Partly done'),
  missed('Missed'),
  booked('Booked'),
  studied('Studied');

  const DayStatus(this.label);
  final String label;
}

extension DayService on LearningStore {
  DayStatus statusOf(DateTime day) {
    final ticks = [
      for (final b in bookingsOn(day))
        if (!b.isSkipped) b.isDone,
      for (final t in topicsOn(day)) t.isDone,
      for (final g in dailyGoalsOn(day)) g.isDoneOn(day),
    ];
    if (ticks.isEmpty) {
      return minutesOn(day) > 0 ? DayStatus.studied : DayStatus.none;
    }
    final done = ticks.where((t) => t).length;
    if (done == ticks.length) return DayStatus.done;
    if (done > 0) return DayStatus.partial;
    return day.isBefore(Clock.today()) ? DayStatus.missed : DayStatus.booked;
  }

  /// Everything to tick on [day]: sessions, topics, practice and tasks.
  ({int done, int total}) ticksOn(DateTime day) {
    final ticks = [
      for (final b in bookingsOn(day))
        if (!b.isSkipped) b.isDone,
      for (final t in topicsOn(day)) t.isDone,
      for (final g in dailyGoalsOn(day)) g.isDoneOn(day),
      for (final t in tasks.all)
        if (t.due?.isSameDay(day) ?? false) t.isDone,
    ];
    return (done: ticks.where((t) => t).length, total: ticks.length);
  }

  int plannedOn(DateTime day) =>
      bookingsOn(day)
          .where((b) => !b.isSkipped)
          .fold(0, (sum, b) => sum + b.duration);

  /// Share of the daily goal reached on [day], from 0 to 1.
  double goalFraction(DateTime day) =>
      (minutesOn(day) / settings.dailyGoalMinutes).clamp(0.0, 1.0);

  int minutesInWeek(DateTime day) {
    final monday = day.startOfWeek;
    return [for (var i = 0; i < 7; i++) minutesOn(monday.plusDays(i))]
        .fold(0, (a, b) => a + b);
  }

  /// Days in a row with study time, ending today or yesterday.
  int get currentStreak {
    var day = Clock.today();
    if (minutesOn(day) == 0) day = day.plusDays(-1);
    var streak = 0;
    while (minutesOn(day) > 0) {
      streak++;
      day = day.plusDays(-1);
    }
    return streak;
  }

  int get longestStreak {
    final days = {
      for (final b in bookings.all)
        if (b.isDone) b.date,
      for (final l in studyLogs.all) l.date,
    }.toList()..sort();
    var best = 0, run = 0;
    DateTime? previous;
    for (final day in days) {
      run = previous != null && previous.daysUntil(day) == 1 ? run + 1 : 1;
      if (run > best) best = run;
      previous = day;
    }
    return best;
  }

  DayChecklist checklistOf(DateTime day) =>
      dayChecklists[day.dayKey] ?? DayChecklist(id: day.dayKey);

  Note? noteOf(DateTime day) =>
      notes.all.where((n) => n.dayKey == day.dayKey).firstOrNull;

  Future<void> saveDayNote(DateTime day, String body) {
    final note =
        noteOf(day) ?? Note(title: Fmt.longDay(day), dayKey: day.dayKey);
    return notes.save(
      note
        ..body = body
        ..updatedAt = Clock.now(),
    );
  }
}
