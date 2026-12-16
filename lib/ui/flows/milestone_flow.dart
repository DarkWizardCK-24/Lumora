import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/milestone.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/format.dart';
import '../utils/app_snack.dart';
import '../widgets/form_dialog.dart';
import 'milestone_detail.dart';

Future<void> editMilestone(BuildContext context, WidgetRef ref, Snapshot s,
    {Milestone? milestone, String? goalId}) async {
  final goals = {for (final g in s.goals.where((g) => !g.archived)) g.id: g.title};
  if (goals.isEmpty) {
    toast(context, 'Set a target first. Milestones belong to a target.', error: true);
    return;
  }
  // Time needed: pick a preset, or leave on Auto and one is worked out from the target.
  final presets = <int>{15, 30, 45, 60, 90, 120, 180, 240, 360, 480, if ((milestone?.estimatedMinutes ?? 0) > 0) milestone!.estimatedMinutes}.toList()..sort();
  final timeOptions = {for (final m in presets) '$m': fmtMinutes(m)};
  final v = await showForm(context,
      title: milestone == null ? 'New milestone' : 'Edit milestone',
      submitLabel: milestone == null ? 'Create and add details' : 'Save',
      fields: [
        const FText('title', 'Title', required: true),
        FChoice('goalId', 'Target', goals),
        const FDate('dueDate', 'Due date'),
        FChoice('estMinutes', 'Time needed', timeOptions, allowNone: true, noneLabel: 'Auto'),
        const FText('criteria', 'Done when…', multiline: true, hint: 'e.g. Solve 10 array problems'),
      ],
      initial: {
        'title': milestone?.title,
        'goalId': milestone?.goalId ?? goalId ?? goals.keys.first,
        'dueDate': milestone?.dueDate,
        'estMinutes': (milestone?.estimatedMinutes ?? 0) > 0 ? '${milestone!.estimatedMinutes}' : null,
        'criteria': milestone?.criteria,
      });
  if (v == null) return;
  final m = milestone ?? Milestone(goalId: v['goalId'] as String, title: v['title'] as String);
  m
    ..title = v['title'] as String
    ..goalId = (v['goalId'] as String?) ?? m.goalId
    ..dueDate = v['dueDate'] as DateTime?
    ..criteria = (v['criteria'] as String?) ?? '';
  final picked = int.tryParse((v['estMinutes'] as String?) ?? '');
  if (picked != null) {
    m.estimatedMinutes = picked;
  } else if (m.estimatedMinutes <= 0) {
    // Auto: share the target's estimated hours across its milestones, else assume an hour.
    final goal = s.goals.where((g) => g.id == m.goalId).firstOrNull;
    final count = s.milestones.where((x) => x.goalId == m.goalId && x.id != m.id).length + 1;
    final total = goal?.estimatedMinutes ?? 0;
    m.estimatedMinutes = total > 0 ? ((total / count / 15).round() * 15).clamp(15, 600) : 60;
  }
  await ref.read(repoProvider).saveMilestone(m);
  // A brand-new milestone opens straight away so steps, programs and notes can be added.
  if (milestone == null && context.mounted) await showMilestoneDetail(context, m);
}
