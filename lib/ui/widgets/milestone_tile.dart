import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/milestone.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pickers.dart';
import '../flows/milestone_detail.dart';
import '../flows/milestone_flow.dart';
import 'confirmation_dialog.dart';
import 'pill.dart';
import 'progress_bar.dart';

class MilestoneTile extends ConsumerWidget {
  const MilestoneTile(this.m, this.s, {super.key, this.showGoal = false});
  final Milestone m;
  final Snapshot s;
  final bool showGoal;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdue = !m.done && m.dueDate != null && m.dueDate!.isBefore(s.today);
    final repo = ref.read(repoProvider);
    final steps = ref.watch(checklistCountsProvider('milestone')).value?[m.id];
    final files = ref.watch(attachmentCountsProvider('milestone')).value?[m.id] ?? 0;
    final accent = m.done ? Palette.success : overdue ? Palette.danger : Theme.of(context).colorScheme.primary;
    Widget chip(IconData i, String t, [Color? c]) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 13, color: c ?? Palette.muted),
          const SizedBox(width: 3),
          Flexible(child: Text(t, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c ?? Palette.muted, fontWeight: FontWeight.w600))),
        ]);
    return Card(
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md), side: BorderSide(color: accent.withValues(alpha: 0.16))),
      child: InkWell(
        onTap: () => showMilestoneDetail(context, m),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 4, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 2, 8),
                child: Row(children: [
                  Checkbox(
                    value: m.done,
                    onChanged: (v) {
                      m.completedAt = v == true ? nowMs() : null;
                      repo.saveMilestone(m);
                    },
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      if (showGoal && (goalTitleOf(s, m.goalId) ?? '').isNotEmpty)
                        Text(goalTitleOf(s, m.goalId)!.toUpperCase(),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, letterSpacing: .5, fontWeight: FontWeight.w800, color: Palette.muted)),
                      Text(m.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(decoration: m.done ? TextDecoration.lineThrough : null, fontWeight: FontWeight.w700, fontSize: 14)),
                      const SizedBox(height: 5),
                      Wrap(spacing: 12, runSpacing: 3, children: [
                        if (m.dueDate != null) chip(Icons.event_outlined, 'Due ${fmtDate(m.dueDate!)}', overdue ? Palette.danger : null),
                        if (m.done) chip(Icons.check_circle_outline, 'Done ${fmtDate(fromMs(m.completedAt!))}', Palette.success),
                        if (m.estimatedMinutes > 0) chip(Icons.schedule_rounded, fmtMinutes(m.estimatedMinutes)),
                        if (steps != null) chip(Icons.checklist_rounded, '${steps.$1}/${steps.$2} steps'),
                        if (files > 0) chip(Icons.attach_file_rounded, '$files attached'),
                      ]),
                      if (!m.done && steps != null && steps.$2 > 0) ...[
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(child: ProgressBar(steps.$1 / steps.$2, color: accent, height: 5)),
                          const SizedBox(width: 8),
                          Text('${(steps.$1 / steps.$2 * 100).round()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent)),
                        ]),
                      ],
                      if (m.criteria.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(m.criteria, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Palette.muted)),
                      ],
                    ]),
                  ),
                  if (overdue) const Pill('Overdue', color: Palette.danger),
                  PopupMenuButton<String>(
                    tooltip: 'More',
                    onSelected: (v) async {
                      if (v == 'open') {
                        await showMilestoneDetail(context, m);
                      } else if (v == 'edit') {
                        await editMilestone(context, ref, s, milestone: m);
                      } else if (await confirm(context, 'Delete milestone?', 'This removes "${m.title}".')) {
                        await repo.deleteMilestone(m.id);
                      }
                    },
                    itemBuilder: (c) => const [
                      PopupMenuItem(value: 'open', child: Text('Checklist and files')),
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
