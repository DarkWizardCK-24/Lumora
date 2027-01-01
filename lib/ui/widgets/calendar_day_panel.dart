import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/goal.dart';
import '../../core/models/attachment.dart';
import '../../core/services/day_status.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../flows/activity_flow.dart';
import '../flows/day_plan_flow.dart';
import '../flows/goal_flow.dart';
import 'attachments_view.dart';
import 'calendar_day_list.dart';
import 'checklist_view.dart';
import 'calendar_item.dart';
import 'progress_bar.dart';
import 'section_card.dart';
import 'day_note.dart';
import 'empty_inline.dart';

class CalendarDayPanel extends ConsumerWidget {
  const CalendarDayPanel({super.key, required this.day, required this.items, required this.s});
  final DateTime day;
  final List<CalendarItem> items;
  final Snapshot s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planned = items.where((i) => (i.activity != null || i.milestone != null) && sameDay(i.when, day));
    final live = planned.where((i) => i.activity?.status != 'skipped').toList();
    final minutes = live.fold<int>(0, (a, i) => a + (i.activity?.plannedMinutes ?? i.milestone!.estimatedMinutes));
    final isToday = sameDay(day, s.today);
    final status = dayStatus(s, day);
    final running = goalsRunningOn(s, day);
    final key = DateFormat('yyyy-MM-dd').format(day);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        title: isToday ? 'Today · ${DateFormat('d MMMM').format(day)}' : DateFormat('EEEE, d MMMM').format(day),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (status != DayStatus.none && status != DayStatus.upcoming)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: dayStatusColor(status).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Text(dayStatusLabel(status), style: TextStyle(color: dayStatusColor(status), fontWeight: FontWeight.w800)),
            ),
          if (!items.any((i) => sameDay(i.when, day)))
            const EmptyInline(text: 'Nothing booked for this day yet.')
          else ...[
            if (live.isNotEmpty)
              Builder(builder: (_) {
                final doneN = live.where((i) => i.isDone).length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: ProgressBar(live.isEmpty ? 0 : doneN / live.length, color: doneN == live.length && live.isNotEmpty ? Palette.success : null, height: 7)),
                      const SizedBox(width: 10),
                      Text('$doneN/${live.length} done', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ]),
                    const SizedBox(height: 4),
                    if (minutes > 0) Text('${fmtMinutes(minutes)} planned', style: const TextStyle(color: Palette.muted, fontSize: 12)),
                  ]),
                );
              }),
            CalendarDayList(day, items, s),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                onPressed: () => addMilestoneToDay(context, ref, s, day),
                icon: const Icon(Icons.add_task_rounded),
                label: const Text('Add milestone')),
            if (live.isNotEmpty)
              OutlinedButton.icon(
                  onPressed: () => setDayDone(ref, s, day, live.any((i) => !i.isDone)),
                  icon: Icon(live.any((i) => !i.isDone) ? Icons.done_all_rounded : Icons.undo_rounded),
                  label: Text(live.any((i) => !i.isDone) ? 'Mark day done' : 'Reopen day')),
            OutlinedButton.icon(
                onPressed: () => editActivity(context, ref, s, day: day),
                icon: const Icon(Icons.event_available_rounded),
                label: const Text('Book a learning')),
            OutlinedButton.icon(
                onPressed: () => editGoal(context, ref, s),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Set a target')),
          ]),
        ]),
      ),
      if (running.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionCard(title: 'Targets running', child: Column(children: [for (final g in running) _TargetRow(g, s, day)])),
      ],
      const SizedBox(height: 16),
      SectionCard(title: 'Checklist for this day', child: ChecklistView(parentType: Parent.day, parentId: key)),
      const SizedBox(height: 16),
      DayNote(day: day),
      const SizedBox(height: 16),
      SectionCard(title: 'Logs, programs and files', child: AttachmentsView(parentType: Parent.day, parentId: key)),
    ]);
  }
}

/// One running target: its colour, how far through its dates the day is, and days left.
class _TargetRow extends StatelessWidget {
  const _TargetRow(this.g, this.s, this.day);
  final Goal g;
  final Snapshot s;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final start = dayOnly(g.startDate);
    final end = dayOnly(g.deadline!);
    final total = end.difference(start).inDays + 1;
    final at = dayOnly(day).difference(start).inDays + 1;
    final left = end.difference(dayOnly(day)).inDays;
    final color = goalColor(s, g);
    return InkWell(
      onTap: () => context.go('/goals/${g.id}'),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(width: 6, height: 38, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(left == 0 ? 'Due today' : 'Day $at of $total · ${left == 1 ? '1 day' : '$left days'} left',
                  style: TextStyle(color: left == 0 ? Palette.danger : Palette.muted, fontSize: 12.5)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Palette.muted),
        ]),
      ),
    );
  }
}
