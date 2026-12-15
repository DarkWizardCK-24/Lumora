import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:lumora/core/models/enums.dart';
import 'package:lumora/core/models/goal.dart';
import 'package:lumora/core/models/milestone.dart';
import 'package:lumora/core/models/note.dart';
import 'package:lumora/core/models/subject.dart';
import 'package:lumora/core/models/topic.dart';
import 'package:lumora/core/services/app_database.dart';
import 'package:lumora/core/services/repository.dart';
import 'package:lumora/core/services/schema.dart';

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

  group('database', () {
    test('migrations create the schema and record the version', () async {
      final v = await db.raw('SELECT MAX(version) v FROM schema_migrations');
      expect(v.first['v'], schemaVersion);
      final tables = (await db.raw("SELECT name FROM sqlite_master WHERE type='table'")).map((r) => r['name']).toSet();
      expect(tables, containsAll(['subjects', 'learning_goals', 'study_sessions', 'sync_outbox', 'deletion_tombstones']));
    });

    test('foreign keys are enforced', () async {
      expect(() => repo.saveTopic(Topic(subjectId: 'missing', name: 'x')), throwsA(isA<DatabaseException>()));
    });

    test('CRUD round-trip with UUID ids', () async {
      final s = Subject(name: 'Python');
      await repo.saveSubject(s);
      expect(s.id.length, 36);
      s.name = 'Python 3';
      await repo.saveSubject(s);
      expect((await repo.subjects()).single.name, 'Python 3');
      await repo.deleteSubject(s.id);
      expect(await repo.subjects(), isEmpty);
    });

    test('deleting a subject keeps linked goals, unlinked; deleting a goal keeps sessions', () async {
      final s = Subject(name: 'S');
      await repo.saveSubject(s);
      final g = Goal(title: 'G', subjectId: s.id);
      await repo.saveGoal(g);
      await repo.saveMilestone(Milestone(goalId: g.id, title: 'M'));
      final sess = await repo.startSession(goalId: g.id, subjectId: s.id, type: SessionType.learning);
      await repo.finishSession(sess);
      await repo.deleteSubject(s.id);
      expect((await repo.goals()).single.subjectId, isNull);
      await repo.deleteGoal(g.id);
      expect(await repo.milestones(), isEmpty);
      expect((await repo.sessions()).single.goalId, isNull);
    });

    test('a failing transaction rolls back completely', () async {
      final s = Subject(name: 'Rollback');
      await expectLater(
          db.transaction((t) async {
            await db.upsert('subjects', s.toMap(), exec: t);
            throw StateError('boom');
          }),
          throwsStateError);
      expect(await repo.subjects(), isEmpty);
      expect(await db.query('sync_outbox'), isEmpty);
    });

    test('notes search matches title, body and tags', () async {
      await repo.saveNote(Note(title: 'Recursion', body: 'base case', tags: 'dsa'));
      await repo.saveNote(Note(title: 'Other', body: 'x'));
      expect((await repo.notes(query: 'base')).length, 1);
      expect((await repo.notes(query: 'dsa')).length, 1);
      expect((await repo.notes(query: 'zzz')), isEmpty);
    });
  });

  group('timer', () {
    test('start is idempotent, finish is idempotent, pause intervals are excluded', () async {
      final a = await repo.startSession(type: SessionType.learning);
      final b = await repo.startSession(type: SessionType.revision);
      expect(b.id, a.id); // no duplicate sessions
      await repo.pauseSession(a);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await repo.resumeSession(a);
      await repo.finishSession(a, notes: 'n');
      await repo.finishSession(a, notes: 'again');
      final done = await repo.sessions();
      expect(done.length, 1);
      expect(done.single.notes, 'n');
      expect((await repo.pauses(a.id)).single.endedAt, isNotNull);
    });

    test('unfinished session is recoverable', () async {
      final s = await repo.startSession(type: SessionType.learning);
      final recovered = await repo.activeSession();
      expect(recovered?.id, s.id);
      expect(await repo.sessions(), isEmpty); // not counted until saved
    });
  });
}
