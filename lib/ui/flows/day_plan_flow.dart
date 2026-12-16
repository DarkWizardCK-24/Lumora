import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/milestone.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/day_status.dart';
import '../../core/services/goal_service.dart';
import '../../core/services/planner_service.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../utils/app_snack.dart';
import '../widgets/form_dialog.dart';

/// When a milestone ticked on [day] counts as finished: today/future is "now",
/// a past day is noon on that day, so catching up on a missed day lands on the right date.
int completionStamp(DateTime day, DateTime today) {
  final d = dayOnly(day);
  return d.isBefore(today) ? DateTime(d.year, d.month, d.day, 12).millisecondsSinceEpoch : nowMs();
}

/// Like adding an item to a table's order: put a milestone on this day,
/// either one you already have or a brand-new one.
Future<void> addMilestoneToDay(BuildContext context, WidgetRef ref, Snapshot s, DateTime day) async {
  final goals = {for (final g in s.goals.where((g) => !g.archived)) g.id: g.title};
  if (goals.isEmpty) {
    toast(context, 'Set a target first. Milestones belong to a target.', error: true);
    return;
  }
  final d = dayOnly(day);
  final existing = [
    for (final m in s.milestones)
      if (goals.containsKey(m.goalId) && !m.done && !(m.dueDate != null && dayOnly(m.dueDate!) == d)) m
  ];
  final running = goalsRunningOn(s, d);
  final v = await showForm(context,
      title: 'Add to ${fmtDate(d)}',
      submitLabel: 'Add',
      fields: [
        if (existing.isNotEmpty)
          FChoice('existing', 'Pick an existing milestone', {for (final m in existing) m.id: '${m.title} · ${goals[m.goalId]}'},
              allowNone: true, noneLabel: 'Create a new one'),
        const FText('title', 'Or write a new milestone', hint: 'e.g. Day 1: loops and functions'),
        FChoice('goalId', 'Target (for a new milestone)', goals),
      ],
      initial: {'goalId': running.isNotEmpty ? running.first.id : goals.keys.first});
  if (v == null) return;
  final repo = ref.read(repoProvider);
  final pickedId = v['existing'] as String?;
  if (pickedId != null) {
    final m = existing.firstWhere((m) => m.id == pickedId);
    m.dueDate = d;
    await repo.saveMilestone(m);
    return;
  }
  final title = ((v['title'] as String?) ?? '').trim();
  if (title.isEmpty) return;
  final goalId = (v['goalId'] as String?) ?? goals.keys.first;
  final goal = s.goals.firstWhere((g) => g.id == goalId);
  final count = s.milestones.where((x) => x.goalId == goalId).length + 1;
  final total = goal.estimatedMinutes ?? 0;
  await repo.saveMilestone(Milestone(
      goalId: goalId,
      title: title,
      dueDate: d,
      estimatedMinutes: total > 0 ? ((total / count / 15).round() * 15).clamp(15, 600) : 60));
}

/// Ticks (or reopens) everything planned on [day] in one go, so a missed day can be caught up.
Future<void> setDayDone(WidgetRef ref, Snapshot s, DateTime day, bool done) async {
  final repo = ref.read(repoProvider);
  final d = dayOnly(day);
  final next = d.add(const Duration(days: 1));
  final stamp = completionStamp(d, s.today);
  for (final a in s.activities) {
    if (a.start.isBefore(d) || !a.start.isBefore(next) || a.status == 'skipped') continue;
    a.status = done ? 'done' : 'planned';
    await repo.saveActivity(a);
  }
  for (final m in s.milestones) {
    if (m.dueDate == null || dayOnly(m.dueDate!) != d || !s.goals.any((g) => g.id == m.goalId && !g.archived)) continue;
    m.completedAt = done ? (m.completedAt ?? stamp) : null;
    await repo.saveMilestone(m);
  }
}
