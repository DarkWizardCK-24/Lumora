import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/attachment.dart';
import '../models/note.dart';
import '../models/study_session.dart';
import 'settings_provider.dart';
import '../services/app_database.dart';
import '../services/attachment_service.dart';
import '../services/coach_service.dart';
import '../services/repository.dart';
import '../services/snapshot.dart';

final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('override in main'));

final repoProvider = Provider<Repository>((ref) => Repository(ref.watch(dbProvider)));


/// Emits whenever any local data changes; data providers watch this.
final changeProvider = StreamProvider<int>((ref) async* {
  var n = 0;
  yield n;
  await for (final _ in ref.watch(dbProvider).changes) {
    yield ++n;
  }
});

/// Everything the analysers need, reloaded when any data changes.
final snapshotProvider = FutureProvider<Snapshot>((ref) async {
  ref.watch(changeProvider);
  final repo = ref.watch(repoProvider);
  final settings = ref.watch(settingsProvider);
  return Snapshot(
    goals: await repo.goals(),
    milestones: await repo.milestones(),
    sessions: await repo.sessions(),
    activities: await repo.activities(),
    problems: await repo.problems(),
    topics: await repo.topics(),
    subjects: await repo.subjects(),
    cards: await repo.flashcards(),
    cardReviews: await repo.cardReviews(),
    attempts: await repo.attempts(),
    milestoneSteps: await repo.checklistCounts('milestone'),
    availability: await repo.availability(),
    minQualifyingMinutes: settings.minQualifyingMinutes,
    dailyTargetMinutes: settings.dailyTargetMinutes,
    studyHour: settings.studyHour,
    streakFreezeEnabled: settings.streakFreeze,
  );
});

final tipsProvider = FutureProvider<List<Tip>>((ref) async {
  final s = await ref.watch(snapshotProvider.future);
  final dismissed = await ref.watch(repoProvider).dismissedTips();
  return CoachService.tips(s, dismissed);
});

final activeSessionProvider = FutureProvider<StudySessionHolder?>((ref) async {
  ref.watch(changeProvider);
  final repo = ref.watch(repoProvider);
  final s = await repo.activeSession();
  return s == null ? null : StudySessionHolder(s, await repo.pauses(s.id));
});

class StudySessionHolder {
  StudySessionHolder(this.session, this.pauses);
  final StudySession session;
  final List<Pause> pauses;
}

final notesProvider = FutureProvider.family<List<Note>, String>((ref, query) async {
  ref.watch(changeProvider);
  return ref.watch(repoProvider).notes(query: query);
});

final checklistProvider = FutureProvider.family<List<ChecklistItem>, (String, String)>((ref, k) async {
  ref.watch(changeProvider);
  return ref.watch(repoProvider).checklist(k.$1, k.$2);
});

final checklistCountsProvider = FutureProvider.family<Map<String, (int, int)>, String>((ref, type) async {
  ref.watch(changeProvider);
  return ref.watch(repoProvider).checklistCounts(type);
});

final attachmentsProvider = FutureProvider.family<List<Attachment>, (String, String)>((ref, k) async {
  ref.watch(changeProvider);
  return ref.watch(repoProvider).attachments(k.$1, k.$2);
});

final attachmentCountsProvider = FutureProvider.family<Map<String, int>, String>((ref, type) async {
  ref.watch(changeProvider);
  return ref.watch(repoProvider).attachmentCounts(type);
});
