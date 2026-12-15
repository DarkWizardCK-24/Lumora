import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:lumora/core/models/activity.dart';
import 'package:lumora/core/models/attachment.dart';
import 'package:lumora/core/models/goal.dart';
import 'package:lumora/core/models/milestone.dart';
import 'package:lumora/core/services/app_database.dart';
import 'package:lumora/core/services/attachment_service.dart';
import 'package:lumora/core/services/day_status.dart';
import 'package:lumora/core/services/repository.dart';
import 'package:lumora/core/services/snapshot.dart';

void main() {
  late AppDatabase db;
  late Repository repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath);
    repo = Repository(db);
  });
  tearDown(() => db.close());

  group('checklists and attachments', () {
    test('checklist items keep order and report done/total per parent', () async {
      await repo.saveChecklistItem(ChecklistItem(parentType: Parent.milestone, parentId: 'm1', text: 'a', position: 0));
      final b = ChecklistItem(parentType: Parent.milestone, parentId: 'm1', text: 'b', position: 1);
      await repo.saveChecklistItem(b);
      await repo.saveChecklistItem(ChecklistItem(parentType: Parent.day, parentId: '2026-12-16', text: 'other'));
      b.done = true;
      await repo.saveChecklistItem(b);

      expect((await repo.checklist(Parent.milestone, 'm1')).map((i) => i.text), ['a', 'b']);
      expect((await repo.checklistCounts(Parent.milestone))['m1'], (1, 2));
      expect((await repo.checklist(Parent.day, '2026-12-16')).single.text, 'other');
    });

    test('attachment lists skip file contents but the file can be read back intact', () async {
      final bytes = Uint8List.fromList('print("hi")\n'.codeUnits);
      final a = Attachment(parentType: Parent.milestone, parentId: 'm1', kind: 'code', name: 'hi.py', language: 'Python', size: bytes.length, data: bytes);
      await repo.saveAttachment(a);

      final listed = (await repo.attachments(Parent.milestone, 'm1')).single;
      expect(listed.name, 'hi.py');
      expect(listed.data, isNull);
      final full = (await repo.attachment(a.id))!;
      expect(full.text, 'print("hi")\n');
      expect((await repo.attachmentCounts(Parent.milestone))['m1'], 1);
    });

    test('deleting a milestone or a target removes its checklist and files', () async {
      final g = Goal(title: 'Python');
      await repo.saveGoal(g);
      final m = Milestone(goalId: g.id, title: 'Loops');
      await repo.saveMilestone(m);
      await repo.saveChecklistItem(ChecklistItem(parentType: Parent.milestone, parentId: m.id, text: 'x'));
      await repo.saveAttachment(Attachment(parentType: Parent.milestone, parentId: m.id, kind: 'file', name: 'a.txt', data: Uint8List(3)));
      await repo.saveAttachment(Attachment(parentType: Parent.goal, parentId: g.id, kind: 'file', name: 'b.txt', data: Uint8List(3)));

      await repo.deleteMilestone(m.id);
      expect(await repo.checklist(Parent.milestone, m.id), isEmpty);
      expect(await repo.attachments(Parent.milestone, m.id), isEmpty);
      await repo.deleteGoal(g.id);
      expect(await repo.attachments(Parent.goal, g.id), isEmpty);
    });
  });

  group('calendar day colours', () {
    final now = DateTime(2026, 12, 16, 12);
    Activity act(DateTime day, {bool done = false, String? status}) {
      final start = DateTime(day.year, day.month, day.day, 18);
      return Activity(title: 't', plannedStart: start.millisecondsSinceEpoch, plannedEnd: start.millisecondsSinceEpoch)
        ..status = status ?? (done ? 'done' : 'planned');
    }

    test('past days are done, partly done or missed; future days are booked', () {
      final past = DateTime(2026, 12, 10), future = DateTime(2026, 12, 20);
      final s = Snapshot(now: now, activities: [
        act(past, done: true), act(past, done: true), // all done
        act(DateTime(2026, 12, 11), done: true), act(DateTime(2026, 12, 11)), // partly
        act(DateTime(2026, 12, 12)), // missed
        act(future),
      ]);
      expect(dayStatus(s, past), DayStatus.done);
      expect(dayStatus(s, DateTime(2026, 12, 11)), DayStatus.partial);
      expect(dayStatus(s, DateTime(2026, 12, 12)), DayStatus.missed);
      expect(dayStatus(s, future), DayStatus.upcoming);
      expect(dayStatus(s, DateTime(2026, 12, 13)), DayStatus.none);
    });

    test('skipped bookings do not count against a day', () {
      final s = Snapshot(now: now, activities: [act(DateTime(2026, 12, 12), status: 'skipped')]);
      expect(dayStatus(s, DateTime(2026, 12, 12)), DayStatus.none);
    });

    test('a target runs from the day it was added to its due date, inclusive', () {
      final g = Goal(title: 'DSA', startDate: DateTime(2026, 12, 1), deadline: DateTime(2026, 12, 20));
      final s = Snapshot(now: now, goals: [g]);
      expect(goalsRunningOn(s, DateTime(2026, 11, 30)), isEmpty);
      expect(goalsRunningOn(s, DateTime(2026, 12, 1)), [g]);
      expect(goalsRunningOn(s, DateTime(2026, 12, 20)), [g]);
      expect(goalsRunningOn(s, DateTime(2026, 12, 21)), isEmpty);
      expect(isDeadlineDay(s, DateTime(2026, 12, 20)), isTrue);
      expect(isDeadlineDay(s, DateTime(2026, 12, 19)), isFalse);
    });
  });
}
