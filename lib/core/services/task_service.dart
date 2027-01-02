import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';

enum TaskGroup {
  overdue('Overdue'),
  today('Today'),
  upcoming('Upcoming'),
  someday('No date'),
  done('Done');

  const TaskGroup(this.label);
  final String label;
}

TaskGroup groupOf(Task task, DateTime today) {
  if (task.isDone) return TaskGroup.done;
  final due = task.due;
  if (due == null) return TaskGroup.someday;
  if (due.isBefore(today)) return TaskGroup.overdue;
  return due.isSameDay(today) ? TaskGroup.today : TaskGroup.upcoming;
}

extension TaskService on LearningStore {
  Map<TaskGroup, List<Task>> get groupedTasks {
    final groups = {for (final g in TaskGroup.values) g: <Task>[]};
    for (final task in tasks.all) {
      groups[groupOf(task, Clock.today())]!.add(task);
    }
    for (final MapEntry(key: group, value: list) in groups.entries) {
      list.sort(
        group == TaskGroup.done
            ? (a, b) => b.doneAt!.compareTo(a.doneAt!)
            : _byDueThenPriority,
      );
    }
    return groups;
  }

  static int _byDueThenPriority(Task a, Task b) {
    if (a.due != null && b.due != null) {
      final byDue = a.due!.compareTo(b.due!);
      if (byDue != 0) return byDue;
    }
    return b.priority.index.compareTo(a.priority.index);
  }

  /// Tasks due on [day]. Today also lists what is overdue.
  List<Task> tasksOn(DateTime day) {
    final isToday = day.isSameDay(Clock.today());
    return tasks.all.where((t) {
      final due = t.due;
      if (due == null) return false;
      return due.isSameDay(day) || (isToday && !t.isDone && due.isBefore(day));
    }).toList()..sort(_byDueThenPriority);
  }

  Future<void> toggleTask(Task task) =>
      tasks.save(task..doneAt = task.isDone ? null : Clock.now());
}
