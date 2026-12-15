import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:lumora/core/models/enums.dart';
import 'package:lumora/core/models/goal.dart';
import 'package:lumora/core/models/note.dart';
import 'package:lumora/core/models/study_session.dart';
import 'package:lumora/core/models/subject.dart';
import 'package:lumora/core/models/topic.dart';
import 'package:lumora/core/services/app_database.dart';
import 'package:lumora/core/services/legacy_cleanup.dart';
import 'package:lumora/core/services/repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('removes the old sample roadmap but keeps anything the user used or made', () async {
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final repo = Repository(db);

    // What the old build auto-added.
    final py = Subject(name: 'Python', category: 'Programming', icon: 'code', color: 0xFF2563EB, targetHours: 200);
    final sql = Subject(name: 'SQL & Databases', category: 'Data', icon: 'data', color: 0xFF0E7490, targetHours: 60);
    await repo.saveSubject(py);
    await repo.saveSubject(sql);
    final unused = Goal(title: 'Phase 1', subjectId: py.id, tags: 'python-mastery-2027, roadmap');
    final usedGoal = Goal(title: 'Phase 2', subjectId: sql.id, tags: 'python-mastery-2027, roadmap');
    await repo.saveGoal(unused);
    await repo.saveGoal(usedGoal);
    await repo.saveTopic(Topic(subjectId: py.id, goalId: unused.id, name: 'Loops'));
    await repo.saveTopic(Topic(subjectId: py.id, goalId: unused.id, name: 'Started', status: 'in_progress'));
    await repo.saveNote(Note(title: 'Roadmap note', tags: 'python-mastery-2027'));

    // The user's own data.
    final mine = Subject(name: 'Guitar', category: 'Music', icon: 'music', color: 0xFF000000);
    await repo.saveSubject(mine);
    await repo.saveGoal(Goal(title: 'Learn 5 songs', subjectId: mine.id));
    await repo.saveNote(Note(title: 'My note'));
    final now = DateTime.now().millisecondsSinceEpoch;
    await repo.saveSession(StudySession(
        goalId: usedGoal.id, subjectId: sql.id, startedAt: now - 3600000, endedAt: now, activeSeconds: 3600,
        status: SessionStatus.completed));

    await removeLegacyRoadmap(db);

    final goals = (await repo.goals()).map((g) => g.title).toSet();
    expect(goals, {'Phase 2', 'Learn 5 songs'}); // goal with a logged session is kept
    expect((await repo.notes()).map((n) => n.title), ['My note']);
    expect((await repo.topics()).map((t) => t.name), ['Started']); // started topic kept
    final subjects = (await repo.subjects()).map((s) => s.name).toSet();
    expect(subjects, {'Python', 'SQL & Databases', 'Guitar'}); // Python still has a topic, SQL a session

    // Runs only once.
    await repo.saveGoal(Goal(title: 'Re-added', tags: 'python-mastery-2027'));
    await removeLegacyRoadmap(db);
    expect((await repo.goals()).any((g) => g.title == 'Re-added'), isTrue);
  });
}
