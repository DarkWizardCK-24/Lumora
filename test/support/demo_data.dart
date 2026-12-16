import 'dart:typed_data';
import 'package:lumora/core/models/activity.dart';
import 'package:lumora/core/models/attachment.dart';
import 'package:lumora/core/models/coding_problem.dart';
import 'package:lumora/core/models/enums.dart';
import 'package:lumora/core/models/goal.dart';
import 'package:lumora/core/models/milestone.dart';
import 'package:lumora/core/models/note.dart';
import 'package:lumora/core/models/study_session.dart';
import 'package:lumora/core/utils/date_format.dart';
import 'package:lumora/core/models/subject.dart';
import 'package:lumora/core/models/topic.dart';
import 'package:lumora/core/services/attachment_service.dart';
import 'package:lumora/core/services/repository.dart';

/// Test fixture: fills an empty database so layout tests can run with data.
Future<void> seedDemoData(Repository repo) async {
  if ((await repo.subjects()).isNotEmpty) return;
  await _addSubjects(repo);
  final subjects = {for (final s in await repo.subjects()) s.name: s};
  final today = dayOnly(DateTime.now());
  DateTime inDays(int d) => today.add(Duration(days: d));

  final python = Goal(
      title: 'Master Python fundamentals',
      description: 'Loops, functions, OOP, files and exceptions.',
      subjectId: subjects['Python']!.id,
      deadline: inDays(24),
      estimatedMinutes: 30 * 60,
      remainingMinutes: 14 * 60,
      priority: 3,
      status: GoalStatus.inProgress,
      startDate: inDays(-18),
      tags: 'python,basics');
  final dsa = Goal(
      title: 'Solve 100 DSA problems',
      subjectId: subjects['Data Structures & Algorithms']!.id,
      deadline: inDays(12),
      estimatedMinutes: 60 * 60,
      remainingMinutes: 38 * 60,
      priority: 2,
      status: GoalStatus.inProgress,
      startDate: inDays(-20),
      tags: 'dsa,interview');
  final sql = Goal(
      title: 'SQL & database fundamentals',
      subjectId: subjects['SQL & Databases']!.id,
      deadline: inDays(45),
      estimatedMinutes: 20 * 60,
      priority: 2,
      status: GoalStatus.notStarted,
      startDate: inDays(-2));
  final flutter = Goal(
      title: 'Ship a Flutter portfolio app',
      subjectId: subjects['Flutter']!.id,
      estimatedMinutes: 40 * 60,
      remainingMinutes: 40 * 60,
      priority: 1,
      status: GoalStatus.paused,
      startDate: inDays(-30));
  for (final g in [python, dsa, sql, flutter]) {
    await repo.saveGoal(g);
  }

  final pyTopics = await repo.topics(subjectId: subjects['Python']!.id);
  for (var i = 0; i < pyTopics.length; i++) {
    pyTopics[i]
      ..goalId = python.id
      ..status = i < 3 ? 'done' : 'todo';
    await repo.saveTopic(pyTopics[i]);
  }
  await repo.saveMilestone(Milestone(goalId: python.id, title: 'Finish loops & functions', dueDate: inDays(-3), completedAt: nowMs() - 3 * 86400000));
  await repo.saveMilestone(Milestone(goalId: python.id, title: 'Build a CLI project with OOP', dueDate: inDays(10), estimatedMinutes: 300));
  await repo.saveMilestone(Milestone(goalId: dsa.id, title: 'Arrays & strings: 30 problems', dueDate: inDays(5), estimatedMinutes: 600));
  await repo.saveMilestone(Milestone(goalId: dsa.id, title: 'Trees & graphs mock test', dueDate: inDays(11), estimatedMinutes: 240));

  // Three weeks of study sessions.
  final pattern = [75, 45, 0, 90, 60, 120, 30, 50, 80, 0, 65, 100, 40, 55, 70, 0, 85, 60, 95, 45, 35];
  for (var i = 0; i < pattern.length; i++) {
    final mins = pattern[i];
    if (mins == 0) continue;
    final day = inDays(-(pattern.length - 1 - i));
    final start = DateTime(day.year, day.month, day.day, 18).millisecondsSinceEpoch;
    final useDsa = i % 3 == 0;
    await repo.saveSession(StudySession(
      subjectId: (useDsa ? subjects['Data Structures & Algorithms'] : subjects['Python'])!.id,
      goalId: (useDsa ? dsa : python).id,
      type: useDsa ? SessionType.codingPractice : SessionType.learning,
      startedAt: start,
      endedAt: start + mins * 60000,
      activeSeconds: mins * 60,
      status: SessionStatus.completed,
      notes: useDsa ? 'Two-pointer patterns' : 'Practised functions',
    ));
  }

  const probs = [
    ('Two Sum', 'LeetCode', 'Easy', ProblemResult.solved),
    ('Valid Parentheses', 'LeetCode', 'Easy', ProblemResult.solved),
    ('Merge Intervals', 'LeetCode', 'Medium', ProblemResult.needsRevision),
    ('Longest Substring Without Repeating', 'LeetCode', 'Medium', ProblemResult.solved),
    ('Word Ladder', 'LeetCode', 'Hard', ProblemResult.unsolved),
    ('Binary Search', 'GeeksforGeeks', 'Easy', ProblemResult.solved),
  ];
  for (var i = 0; i < probs.length; i++) {
    final p = probs[i];
    await repo.saveProblem(CodingProblem(
      title: p.$1,
      platform: p.$2,
      difficulty: p.$3,
      result: p.$4,
      attemptedAt: DateTime.now().subtract(Duration(days: i * 2)).millisecondsSinceEpoch,
      minutes: 15 + i * 7,
      subjectId: subjects['Data Structures & Algorithms']!.id,
      revisionRequired: p.$4 == ProblemResult.needsRevision,
    ));
  }

  await repo.saveNote(Note(
      title: 'Python: list comprehensions',
      body: '# List comprehensions\n\n- Faster and clearer than loops for simple maps\n- `[x*x for x in range(5)]`\n\n**Remember:** keep them readable.',
      subjectId: subjects['Python']!.id,
      tags: 'python,cheatsheet',
      favorite: true));
  await repo.saveNote(Note(title: 'Big-O quick reference', body: '- O(1) hash lookup\n- O(log n) binary search\n- O(n log n) sorting', tags: 'dsa'));

  final base = DateTime(today.year, today.month, today.day, 18);
  for (final a in [
    ('Learn: File handling', ActivityKind.study, 0, 45, false),
    ('Practice: File handling', ActivityKind.practice, 0, 30, false),
    ('Revise recent topics', ActivityKind.revision, 1, 20, false),
    ('Learn: Exceptions', ActivityKind.study, 2, 45, false),
    ('Assess: CLI project', ActivityKind.assessment, 5, 30, false),
  ]) {
    final start = base.add(Duration(days: a.$3));
    await repo.saveActivity(Activity(
      title: a.$1,
      kind: a.$2,
      goalId: python.id,
      subjectId: subjects['Python']!.id,
      plannedStart: start.millisecondsSinceEpoch,
      plannedEnd: start.add(Duration(minutes: a.$4)).millisecondsSinceEpoch,
      plannedMinutes: a.$4,
      generated: true,
    ));
  }

  // A fortnight of past bookings so the calendar shows done, partly done and missed days.
  Future<void> book(String title, int dayOffset, int minutes, {required bool done, Goal? goal}) async {
    final start = DateTime(today.year, today.month, today.day, 19).add(Duration(days: dayOffset));
    await repo.saveActivity(Activity(
      title: title,
      goalId: (goal ?? python).id,
      plannedStart: start.millisecondsSinceEpoch,
      plannedEnd: start.add(Duration(minutes: minutes)).millisecondsSinceEpoch,
      plannedMinutes: minutes,
      status: done ? 'done' : 'planned',
    ));
  }

  await book('Python: loops', -9, 60, done: true);
  await book('Python: functions', -8, 60, done: true);
  await book('DSA: arrays', -8, 45, done: true, goal: dsa);
  await book('Python: files', -7, 60, done: false);
  await book('DSA: two pointers', -6, 45, done: true, goal: dsa);
  await book('Python: OOP', -5, 60, done: true);
  await book('DSA: stacks', -5, 45, done: false, goal: dsa);
  await book('Python: exceptions', -3, 60, done: true);
  await book('DSA: binary search', -2, 45, done: false, goal: dsa);
  await book('Python: modules', -1, 60, done: true);
  await book('DSA: hash maps', 3, 45, done: false, goal: dsa);
  await book('Python: OOP project', 4, 90, done: false);

  // A milestone with a checklist and a program attached, plus a checklist and note for today.
  final cli = (await repo.milestones(goalId: python.id)).firstWhere((m) => m.title.startsWith('Build a CLI'));
  for (final (i, t) in ['Plan the commands', 'Write the Expense class', 'Save data to a file', 'Add tests'].indexed) {
    await repo.saveChecklistItem(ChecklistItem(parentType: Parent.milestone, parentId: cli.id, text: t, done: i < 2, position: i));
  }
  const code = 'class Expense:\n    def __init__(self, name, amount):\n        self.name = name\n        self.amount = amount\n\n    def __str__(self):\n        return f"{self.name}: {self.amount}"\n';
  final bytes = Uint8List.fromList(code.codeUnits);
  await repo.saveAttachment(Attachment(
      parentType: Parent.milestone, parentId: cli.id, kind: 'code', name: 'expense.py', language: 'Python', size: bytes.length, data: bytes));
  final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
  for (final (i, t) in ['Revise yesterday\'s notes', 'Solve 2 array problems', 'Log the session'].indexed) {
    await repo.saveChecklistItem(ChecklistItem(parentType: Parent.day, parentId: todayKey, text: t, done: i == 0, position: i));
  }
  await repo.saveNote(Note(title: 'Notes · today', body: 'Loops finally clicked. Need more practice with nested ones.', tags: 'day-$todayKey'));
}

Future<void> _addSubjects(Repository repo) async {
  const defs = [
    ('Python', 'Programming', 'code', 0xFF2563EB, ['Functions', 'OOP', 'File handling']),
    ('Data Structures & Algorithms', 'Problem solving', 'psychology', 0xFF7C3AED, ['Arrays & strings', 'Trees', 'Graphs']),
    ('SQL & Databases', 'Data', 'data', 0xFF0E7490, ['Joins', 'Indexes']),
    ('Flutter', 'Mobile', 'phone', 0xFF0891B2, ['Widgets & layout', 'State management']),
  ];
  for (final (name, cat, icon, color, topics) in defs) {
    final s = Subject(name: name, category: cat, icon: icon, color: color, targetHours: 20);
    await repo.saveSubject(s);
    for (final t in topics) {
      await repo.saveTopic(Topic(subjectId: s.id, name: t, estimatedMinutes: 90));
    }
  }
}
