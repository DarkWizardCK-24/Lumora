import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';
import 'daily_goal_service.dart';
import 'topic_service.dart';

enum TargetHealth {
  done('Finished'),
  onTrack('On track'),
  atRisk('Running late'),
  overdue('Overdue'),
  notStarted('Not started');

  const TargetHealth(this.label);
  final String label;
}

class TargetForecast {
  const TargetForecast(this.health, this.progress, this.finish);

  final TargetHealth health;

  /// From 0 to 1.
  final double progress;

  /// Expected finish date at the pace so far, when there is any pace.
  final DateTime? finish;
}

/// Projects a finish date by carrying on at the average pace since the start.
TargetForecast forecast(Target target, double progress, DateTime today) {
  if (target.isDone) {
    return TargetForecast(TargetHealth.done, 1, target.doneAt);
  }
  final late = today.isAfter(target.due);
  if (progress <= 0) {
    return TargetForecast(
      late ? TargetHealth.overdue : TargetHealth.notStarted,
      0,
      null,
    );
  }
  final elapsed = target.start.daysUntil(today) + 1;
  final totalDays = ((elapsed < 1 ? 1 : elapsed) / progress).ceil();
  // A tiny first step would otherwise project centuries ahead.
  final finish = target.start.plusDays(totalDays.clamp(1, 3650) - 1);
  final expected = finish.isBefore(today) ? today : finish;
  return TargetForecast(
    late
        ? TargetHealth.overdue
        : expected.isAfter(target.due)
        ? TargetHealth.atRisk
        : TargetHealth.onTrack,
    progress,
    expected,
  );
}

extension TargetService on LearningStore {
  List<Target> get activeTargets =>
      targets.all.where((t) => !t.isDone).toList()
        ..sort((a, b) => a.due.compareTo(b.due));

  List<Target> get finishedTargets =>
      targets.all.where((t) => t.isDone).toList()
        ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));

  List<Target> targetsOn(DateTime day) =>
      activeTargets.where((t) => t.runsOn(day)).toList();

  int minutesFor(Target target) =>
      bookings.all
          .where((b) => b.isDone && b.targetId == target.id)
          .fold(0, (sum, b) => sum + b.duration) +
      studyLogs.all
          .where((l) => l.targetId == target.id)
          .fold(0, (sum, l) => sum + l.minutes);

  int minutesForOn(Target target, DateTime day) =>
      bookingsOn(day)
          .where((b) => b.isDone && b.targetId == target.id)
          .fold(0, (sum, b) => sum + b.duration) +
      studyLogs.all
          .where((l) => l.targetId == target.id && l.date.isSameDay(day))
          .fold(0, (sum, l) => sum + l.minutes);

  /// The share of topics covered. A target without topics uses the average of
  /// its practice, checklist and hours.
  double progressOf(Target target) {
    if (target.isDone) return 1;
    final parts = [
      for (final t in topics.all)
        if (t.targetId == target.id) t.progress,
    ];
    if (parts.isEmpty) parts.addAll(_otherProgress(target));
    return parts.isEmpty ? 0 : parts.reduce((a, b) => a + b) / parts.length;
  }

  List<double> _otherProgress(Target target) => [
    ?practiceProgressOf(target),
    if (target.checklist.isNotEmpty) target.checklist.fraction,
    if (target.goalHours > 0)
      (minutesFor(target) / (target.goalHours * 60)).clamp(0.0, 1.0),
  ];

  TargetForecast forecastOf(Target target) =>
      forecast(target, progressOf(target), Clock.today());

  Future<void> toggleTarget(Target target) =>
      targets.save(target..doneAt = target.isDone ? null : Clock.now());

  List<Attachment> attachmentsOf(String ownerId) =>
      attachments.all.where((a) => a.ownerId == ownerId).toList();

  /// Removes the target with its topics, practice and files. Notes, bookings,
  /// logs and tasks stay, because they are part of the learner's history.
  Future<void> deleteTarget(Target target) async {
    for (final topic in topicsOf(target)) {
      await deleteTopic(topic);
    }
    await dailyGoals.deleteAll(dailyGoalsOf(target));
    await deleteAttachments(attachmentsOf(target.id));
    await bookings.saveAll([
      for (final b in bookings.all.where((b) => b.targetId == target.id))
        b..targetId = null,
    ]);
    await tasks.saveAll([
      for (final t in tasks.all.where((t) => t.targetId == target.id))
        t..targetId = null,
    ]);
    await targets.delete(target);
  }
}
