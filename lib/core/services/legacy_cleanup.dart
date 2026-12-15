import 'app_database.dart';
import 'repository.dart';

/// Older builds pre-filled every new account with a "Python Mastery" roadmap
/// (10 goals, 42 topics, 3 notes). That was placeholder content, not the user's
/// own data, so it is removed once on sign-in.
///
/// Anything the user actually worked with is kept: a roadmap goal with study
/// sessions logged against it stays, topics already started stay, and a subject
/// is only removed if nothing at all points to it any more.
const _roadmapTag = 'python-mastery-2027';
const _roadmapSubjects = {'python', 'data structures & algorithms', 'sql & databases', 'fastapi & backend', 'devops'};
const _cleanupPref = 'legacy_roadmap_removed';

Future<void> removeLegacyRoadmap(AppDatabase db) async {
  if (await db.pref(_cleanupPref) != null) return;
  final repo = Repository(db);

  final roadmapGoals = (await repo.goals()).where((g) => g.tagList.contains(_roadmapTag)).toList();
  if (roadmapGoals.isNotEmpty) {
    final importedAt = roadmapGoals.map((g) => g.createdAt).reduce((a, b) => a < b ? a : b);

    for (final g in roadmapGoals) {
      final used = await db.raw('SELECT COUNT(*) c FROM study_sessions WHERE goal_id = ?', [g.id]);
      if ((used.first['c'] as int) > 0) continue;
      // Untouched roadmap topics go with their goal; started ones are kept.
      for (final t in await db.query('topics', where: 'goal_id = ? AND status = ?', args: [g.id, 'todo'])) {
        await repo.deleteTopic(t['id'] as String);
      }
      await repo.deleteGoal(g.id);
    }

    for (final n in await repo.notes()) {
      if (n.tags.split(',').map((e) => e.trim()).contains(_roadmapTag)) await repo.deleteNote(n.id);
    }

    // Subjects the roadmap created (same import moment) and that are now empty.
    for (final s in await repo.subjects()) {
      if (!_roadmapSubjects.contains(s.name.toLowerCase())) continue;
      if ((s.createdAt - importedAt).abs() > 60 * 1000) continue;
      final topics = await db.raw('SELECT COUNT(*) c FROM topics WHERE subject_id = ?', [s.id]);
      if ((topics.first['c'] as int) > 0) continue;
      if (await repo.subjectLinkCounts(s.id) > 0) continue;
      await repo.deleteSubject(s.id);
    }
  }
  await db.setPref(_cleanupPref, '1');
}
