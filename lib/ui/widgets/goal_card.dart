import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/colors/app_colors.dart';
import '../../core/colors/status_colors.dart';
import '../../core/models/goal.dart';
import '../../core/services/goal_analyzer.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/format.dart';
import 'pill.dart';
import 'progress_bar.dart';

class GoalCard extends StatelessWidget {
  const GoalCard(this.goal, this.s, {super.key, this.dense = false});
  final Goal goal;
  final Snapshot s;
  final bool dense;
  @override
  Widget build(BuildContext context) {
    final a = GoalAnalyzer.analyze(goal, s);
    final accent = deadlineColor(a.status);
    final total = GoalAnalyzer.totalMinutes(goal, s, remaining: a.remainingMinutes);
    final left = a.status == DeadlineStatus.completed ? 0 : a.remainingMinutes;
    return Card(
      elevation: 4,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg), side: BorderSide(color: accent.withValues(alpha: 0.18))),
      child: InkWell(
        onTap: () => context.go('/goals/${goal.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(height: 4, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Text(goal.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.25))),
                const SizedBox(width: 8),
                Text('${(a.progress * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: accent)),
              ]),
              const SizedBox(height: 8),
              ProgressBar(a.progress, color: accent, height: 6),
              const SizedBox(height: 10),
              Wrap(spacing: 5, runSpacing: 5, children: [
                Pill(goal.status.label, color: statusColor(goal.status)),
                Pill(a.status.label, color: deadlineColor(a.status)),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.event_outlined, size: 13, color: Palette.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                      [
                        goal.deadline == null ? 'No deadline' : 'Due ${fmtDate(goal.deadline!)}',
                        if (total != null) '${fmtMinutes(total)} total',
                        if (left != null) '${fmtMinutes(left)} left',
                        if (a.loggedMinutes > 0 && total == null) '${fmtMinutes(a.loggedMinutes)} logged',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Palette.muted, fontSize: 11.5)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
