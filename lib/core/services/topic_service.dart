import 'dart:math';

import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';
import 'target_service.dart';

/// A day for each of [count] topics, in order, from [first] to [last].
///
/// With [perDay] topics a day they start at once and fill day after day. When
/// that does not fit, each day gets as many as it takes to finish by [last].
/// Zero spreads them evenly instead. [taken] counts what days already hold.
List<DateTime> planDays(
  int count,
  DateTime first,
  DateTime last, {
  required int perDay,
  Map<String, int> taken = const {},
}) {
  final length = max(1, first.daysUntil(last) + 1);
  if (perDay == 0) {
    return [
      for (var i = 0; i < count; i++) first.plusDays(i * length ~/ count),
    ];
  }
  final days = [for (var i = 0; i < length; i++) first.plusDays(i)];
  int free(DateTime day, int limit) => max(0, limit - (taken[day.dayKey] ?? 0));
  var limit = perDay;
  while (days.fold(0, (sum, d) => sum + free(d, limit)) < count) {
    limit++;
  }
  return [
    for (final day in days)
      for (var i = free(day, limit); i > 0; i--) day,
  ].take(count).toList();
}

/// What is left of a target: open topics, days, and topics a day to make it.
typedef TopicPace = ({int open, int days, int needed});

extension TopicService on LearningStore {
  static int _byPlan(Topic a, Topic b) {
    final byDay = a.day.compareTo(b.day);
    return byDay != 0 ? byDay : a.order.compareTo(b.order);
  }

  /// Topics of [target] in the order they are planned.
  List<Topic> topicsOf(Target target) =>
      topics.all.where((t) => t.targetId == target.id).toList()..sort(_byPlan);

  List<Topic> lateTopicsOf(Target target) =>
      topicsOf(target).where((t) => t.isLate).toList();

  Topic? nextTopicOf(Target target) =>
      topicsOf(target).where((t) => !t.isDone).firstOrNull;

  /// Topics planned for, or covered on, exactly [day].
  List<Topic> topicsOn(DateTime day) =>
      topics.all
          .where(
            (t) =>
                t.shownOn.isSameDay(day) &&
                (t.isDone || !(targets[t.targetId]?.isDone ?? true)),
          )
          .toList()
        ..sort(_byPlan);

  /// What to show on [day]: its topics and, today, the ones left behind.
  List<Topic> topicsToDo(DateTime day) => [
    if (day.isSameDay(Clock.today()))
      ...topics.all
          .where((t) => t.isLate && !(targets[t.targetId]?.isDone ?? true))
          .toList()
        ..sort(_byPlan),
    ...topicsOn(day),
  ];

  /// The next topic planned after today, over all active targets.
  Topic? get upcomingTopic =>
      (topics.all
              .where(
                (t) =>
                    !t.isDone &&
                    t.day.isAfter(Clock.today()) &&
                    !(targets[t.targetId]?.isDone ?? true),
              )
              .toList()
            ..sort(_byPlan))
          .firstOrNull;

  /// The first day a topic of [target] can be planned for.
  DateTime firstTopicDay(Target target) =>
      target.start.isAfter(Clock.today()) ? target.start : Clock.today();

  /// How many topics of [target] each day holds, without those in [except].
  Map<String, int> topicsPerDayOf(
    Target target, {
    Set<Topic> except = const {},
  }) {
    final counts = <String, int>{};
    for (final t in topics.all) {
      if (t.targetId != target.id || except.contains(t)) continue;
      counts.update(t.shownOn.dayKey, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  TopicPace paceOf(Target target) {
    final open = topicsOf(target).where((t) => !t.isDone).length;
    final days = max(0, firstTopicDay(target).daysUntil(target.due) + 1);
    return (
      open: open,
      days: days,
      needed: days == 0 ? open : (open / days).ceil(),
    );
  }

  /// Adds [titles] on the next free days of [target].
  Future<void> addTopics(Target target, List<String> titles) {
    final days = planDays(
      titles.length,
      firstTopicDay(target),
      target.due,
      perDay: target.topicsPerDay,
      taken: topicsPerDayOf(target),
    );
    final last = topicsOf(target).fold(0, (top, t) => max(top, t.order));
    return topics.saveAll([
      for (final (i, title) in titles.indexed)
        Topic(
          targetId: target.id,
          title: title,
          day: days[i],
          order: last + i + 1,
        ),
    ]);
  }

  /// Plans the open topics of [target] again from today, in the same order.
  Future<void> replanTopics(Target target) {
    final open = topicsOf(target).where((t) => !t.isDone).toList();
    final days = planDays(
      open.length,
      firstTopicDay(target),
      target.due,
      perDay: target.topicsPerDay,
      taken: topicsPerDayOf(target, except: open.toSet()),
    );
    return topics.saveAll([
      for (final (i, topic) in open.indexed)
        topic
          ..day = days[i]
          ..order = i,
    ]);
  }

  Future<void> toggleTopic(Topic topic) =>
      topics.save(topic..doneAt = topic.isDone ? null : Clock.now());

  /// The note written for [topic]. It is also listed in Notes.
  Note? noteOfTopic(Topic topic) =>
      notes.all.where((n) => n.topicId == topic.id).firstOrNull;

  Future<void> saveTopicNote(Topic topic, String body) => notes.save(
    (noteOfTopic(topic) ?? Note(title: topic.title, topicId: topic.id))
      ..body = body
      ..updatedAt = Clock.now(),
  );

  /// Whether deleting [topic] would lose more than its title.
  bool hasContent(Topic topic) =>
      topic.checklist.isNotEmpty || attachmentsOf(topic.id).isNotEmpty;

  /// Removes the topic with its files. Its written note stays in Notes.
  Future<void> deleteTopic(Topic topic) async {
    await deleteAttachments(attachmentsOf(topic.id));
    await topics.delete(topic);
  }
}
