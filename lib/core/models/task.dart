import '../utils/dates.dart';
import '../utils/ids.dart';
import 'check_item.dart';
import 'entity.dart';

enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);
  final String label;
}

/// A to-do item, with an optional due date, target and sub-steps.
class Task implements HasChecklist {
  Task({
    String? id,
    required this.title,
    this.details = '',
    this.due,
    this.priority = TaskPriority.medium,
    this.targetId,
    this.doneAt,
    List<CheckItem>? checklist,
  }) : id = id ?? newId(),
       checklist = checklist ?? [];

  factory Task.fromJson(Json j) => Task(
    id: j['id'],
    title: j['title'],
    details: j['details'] ?? '',
    due: j['due'] == null ? null : parseDay(j['due']),
    priority: enumByName(
      TaskPriority.values,
      j['priority'],
      TaskPriority.medium,
    ),
    targetId: j['targetId'],
    doneAt: dateOrNull(j['doneAt']),
    checklist: CheckItem.listFrom(j['checklist']),
  );

  @override
  final String id;
  String title;
  String details;
  DateTime? due;
  TaskPriority priority;
  String? targetId;
  DateTime? doneAt;
  @override
  final List<CheckItem> checklist;

  bool get isDone => doneAt != null;

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'details': details,
    'due': due?.dayKey,
    'priority': priority.name,
    'targetId': targetId,
    'doneAt': doneAt?.toIso8601String(),
    'checklist': checklist.toJsonList(),
  };
}
