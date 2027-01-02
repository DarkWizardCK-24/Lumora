import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';
import 'daily_goal_service.dart';
import 'target_service.dart';
import 'task_service.dart';
import 'topic_service.dart';

/// The text of one reminder on screen.
class ReminderMessage {
  const ReminderMessage({required this.subject, required this.lines});

  final String subject;
  final List<String> lines;

  String get body => lines.join('\n');
}

/// The reminder slot that should be shown now, or null.
///
/// Only the latest slot that has passed counts, so opening the app in the
/// evening does not also replay the morning reminder.
int? dueSlot(AppSettings settings, DateTime now) {
  if (!settings.remindersOn) return null;
  final minute = now.hour * 60 + now.minute;
  int? latest;
  for (var i = 0; i < settings.reminderTimes.length; i++) {
    final time = settings.reminderTimes[i];
    if (time > minute) continue;
    if (latest == null || time >= settings.reminderTimes[latest]) latest = i;
  }
  if (latest == null || settings.remindersShown['$latest'] == now.dayKey) {
    return null;
  }
  return latest;
}

extension ReminderService on LearningStore {
  ReminderMessage buildReminder() {
    final today = Clock.today();
    final open = bookingsOn(today)
        .where((b) => b.status == BookingStatus.planned)
        .toList();
    final topics = topicsToDo(today).where((t) => !t.isDone).toList();
    final practice = dailyGoalsOn(today)
        .where((g) => !g.isDoneOn(today))
        .length;
    final dueTasks = tasksOn(today).where((t) => !t.isDone).length;
    final left = settings.dailyGoalMinutes - minutesOn(today);
    final behind = activeTargets.where((t) {
      final health = forecastOf(t).health;
      return health == TargetHealth.atRisk || health == TargetHealth.overdue;
    });
    return ReminderMessage(
      subject: left <= 0
          ? 'Daily goal reached. Nice work!'
          : '${Fmt.minutes(left)} left to reach today\'s goal',
      lines: [
        if (open.isNotEmpty)
          'Next: ${open.first.title} at '
              '${Fmt.timeOfDay(open.first.startMinute)}'
              '${open.length > 1 ? ' (+${open.length - 1} more)' : ''}',
        if (topics.isNotEmpty)
          'To cover: ${topics.first.title}'
              '${topics.length > 1 ? ' (+${topics.length - 1} more)' : ''}',
        if (practice > 0) '$practice practice step${practice == 1 ? '' : 's'}',
        if (dueTasks > 0) '$dueTasks task${dueTasks == 1 ? '' : 's'} due',
        for (final t in behind.take(3))
          '${t.title}: ${forecastOf(t).health.label.toLowerCase()}, '
              'due ${Fmt.relativeDay(t.due)}',
        if (open.isEmpty &&
            topics.isEmpty &&
            practice == 0 &&
            dueTasks == 0 &&
            behind.isEmpty)
          'Nothing else is waiting today.',
      ],
    );
  }
}
