import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/ui/flows/attachment_flow.dart';
import 'package:lumora/ui/flows/topic_flow.dart';
import 'package:lumora/ui/ui.dart';

import '../support/memory_storage.dart';

void main() {
  final today = DateTime(2027, 1, 14); // a Thursday
  late MemoryRecordStore records;
  late LearningStore store;
  late Target target;

  setUp(() async {
    Clock.source = () => DateTime(2027, 1, 14, 10);
    records = MemoryRecordStore();
    store = LearningStore(records);
    target = Target(title: 'Python', start: today, due: today.plusDays(9));
    await store.targets.save(target);
  });

  Topic topic(int day, {String title = 'x', bool done = false}) => Topic(
    targetId: target.id,
    title: title,
    day: today.plusDays(day),
    doneAt: done ? Clock.now() : null,
  );

  List<int> plan(
    int count,
    int length,
    int perDay, [
    Map<int, int> taken = const {},
  ]) => [
    for (final d in planDays(
      count,
      today,
      today.plusDays(length - 1),
      perDay: perDay,
      taken: {
        for (final MapEntry(:key, :value) in taken.entries)
          today.plusDays(key).dayKey: value,
      },
    ))
      today.daysUntil(d),
  ];

  group('planning', () {
    test('fills one or two a day from the first day', () {
      expect(plan(3, 10, 1), [0, 1, 2]);
      expect(plan(5, 10, 2), [0, 0, 1, 1, 2]);
      expect(plan(0, 10, 1), isEmpty);
    });

    test('keeps the finish date by planning more a day', () {
      expect(plan(5, 3, 1), [0, 0, 1, 1, 2]);
      expect(plan(3, 1, 1), [0, 0, 0]);
      expect(plan(2, -4, 1), [0, 0]);
    });

    test('spreads evenly and respects full days', () {
      expect(plan(2, 10, 0), [0, 5]);
      expect(plan(2, 5, 1, {0: 1, 2: 1}), [1, 3]);
    });

    test('new topics go on the next free days', () async {
      await store.addTopics(target, ['a', 'b']);
      await store.addTopics(target, ['c']);
      expect(
        [for (final t in store.topicsOf(target)) (t.title, t.day)],
        [('a', today), ('b', today.plusDays(1)), ('c', today.plusDays(2))],
      );
    });

    test('planning again moves only open topics, in order', () async {
      final done = topic(0, title: 'done', done: true);
      final late = topic(-3, title: 'late'), next = topic(4, title: 'next');
      await store.topics.saveAll([next, late, done]);
      await store.replanTopics(target);
      expect(done.day, today);
      expect(late.day, today.plusDays(1));
      expect(next.day, today.plusDays(2));
    });

    test('the pace says how many a day are needed', () async {
      await store.topics.saveAll([for (var i = 0; i < 11; i++) topic(0)]);
      expect(store.paceOf(target), (open: 11, days: 10, needed: 2));
      target.due = today.plusDays(-1);
      expect(store.paceOf(target).days, 0);
    });
  });

  test('a topic counts on the day it is covered', () async {
    final late = topic(-2), ahead = topic(3);
    await store.topics.saveAll([late, ahead]);
    expect(store.topicsToDo(today), [late]);
    expect(store.topicsOn(today), isEmpty);
    await store.toggleTopic(late);
    await store.toggleTopic(ahead);
    expect(store.topicsToDo(today), [late, ahead]);
    expect(store.ticksOn(today), (done: 2, total: 2));
    expect(store.statusOf(today), DayStatus.done);
    await store.toggleTopic(ahead);
    expect(ahead.day, today.plusDays(3));
    expect(store.topicsToDo(today), [late]);
  });

  test('topics decide the progress, a checklist counts in part', () async {
    final half = topic(1)
      ..checklist.addAll([
        CheckItem(text: 'a', done: true),
        CheckItem(text: 'b'),
      ]);
    await store.topics.saveAll([topic(0, done: true), half]);
    expect(store.progressOf(target), 0.75);
  });

  test('practice follows its weekdays until the target is due', () async {
    final g = DailyGoal(
      targetId: target.id,
      title: 'x',
      from: today,
      weekdays: [4, 5],
    );
    expect(isPlannedOn(g, target, today), isTrue);
    expect(isPlannedOn(g, target, today.plusDays(2)), isFalse);
    expect(isPlannedOn(g, target, today.plusDays(14)), isFalse);
    expect(plannedCount(g, target), 4);
    await store.dailyGoals.save(g);
    await store.toggleDailyGoal(g, today);
    expect(store.progressOf(target), 0.25);
    await store.toggleDailyGoal(g, today);
    expect(g.isDoneOn(today), isFalse);
  });

  test('the written note is a real note and outlives the topic', () async {
    final t = topic(0, title: 'Loops');
    await store.topics.save(t);
    await store.saveTopicNote(t, 'for and while');
    await store.saveTopicNote(t, 'for, while, break');
    final note = store.notes.all.single;
    expect((note.title, note.body), ('Loops', 'for, while, break'));
    expect(Note.fromJson(note.toJson()).topicId, t.id);
    await store.deleteTarget(target);
    expect(store.topics.all, isEmpty);
    expect(store.notes.all, [note]);
  });

  test('code files become readable code, the rest stay files', () async {
    final code = utf8.encode('print("hi")\r\n');
    await storeFile(store, 't', 'a.py', code, asCode: true);
    await storeFile(store, 't', 'b.py', code);
    await storeFile(store, 't', 'c.pdf', code, asCode: true);
    final broken = Uint8List.fromList([0xff, 0xfe, 0x00]);
    await storeFile(store, 't', 'd.py', broken, asCode: true);
    final items = {for (final a in store.attachmentsOf('t')) a.name: a};
    expect(items['a.py']!.code, 'print("hi")\n');
    expect(items['a.py']!.language, 'Python');
    for (final name in ['b.py', 'c.pdf', 'd.py']) {
      expect(items[name]!.kind, AttachmentKind.file, reason: name);
    }
    expect(await store.readFile(items['d.py']!), broken);
  });

  test('pasted lists lose their bullets and empty lines', () {
    expect(topicLines('1. Loops\n\n- Lists \n* Sets\n3D plots\n-5 degrees'), [
      'Loops',
      'Lists',
      'Sets',
      '3D plots',
      '-5 degrees',
    ]);
  });

  test('milestones and one-day targets of older versions move over', () async {
    Map<String, Object?> old(String id, Map<String, Object?> more) => {
      'id': id,
      'targetId': target.id,
      'title': id,
      ...more,
    };
    await records.putAll({
      'milestone/m': jsonEncode(
        old('m', {
          'due': '2027-01-20',
          'doneAt': null,
          'checklist': [
            {'id': 'c', 'text': 'step', 'done': true},
          ],
        }),
      ),
      'daily/once': jsonEncode(
        old('once', {
          'from': '2027-01-12',
          'date': '2027-01-12',
          'weekdays': [1],
          'doneOn': ['2027-01-13'],
        }),
      ),
      'daily/repeat': jsonEncode(
        old('repeat', {
          'from': '2027-01-12',
          'date': null,
          'weekdays': [1, 2],
          'doneOn': ['2027-01-12'],
        }),
      ),
    });
    await store.attachments.save(
      Attachment(
        ownerId: 'm',
        kind: AttachmentKind.code,
        name: 'a.py',
        code: 'x',
      ),
    );

    final moved = LearningStore(records);
    await pumpEventQueue();
    final milestone = moved.topics['m']!, once = moved.topics['once']!;
    expect(milestone.day, DateTime(2027, 1, 20));
    expect(milestone.checklist.single.done, isTrue);
    expect(moved.attachmentsOf(milestone.id), hasLength(1));
    expect(once.shownOn, DateTime(2027, 1, 13));
    expect(moved.dailyGoals.all.single.id, 'repeat');
    expect(records.readAll().keys, isNot(contains('milestone/m')));
    expect(records.readAll().keys, isNot(contains('daily/once')));

    // Opening again changes nothing, not even what was edited since.
    await moved.topics.save(milestone..title = 'New name');
    final again = LearningStore(records);
    expect(again.topics['m']!.title, 'New name');
    expect(again.topics.length, 2);
  });
}
