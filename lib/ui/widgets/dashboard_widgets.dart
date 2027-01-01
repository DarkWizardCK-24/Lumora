import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/milestone.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pickers.dart';
import '../flows/milestone_detail.dart';
import 'section_card.dart';

/// Seven bars, Monday to Sunday: how much you studied each day against your daily goal.
class WeekActivityCard extends StatelessWidget {
  const WeekActivityCard(this.s, {super.key, required this.dailyTarget});
  final Snapshot s;
  final int dailyTarget;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final monday = s.today.subtract(Duration(days: s.today.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
    final mins = [for (final d in days) s.minutesOn(d)];
    final top = [dailyTarget, ...mins, 30].reduce((a, b) => a > b ? a : b).toDouble();
    final total = mins.fold<int>(0, (a, b) => a + b);
    final hit = mins.where((m) => dailyTarget > 0 && m >= dailyTarget).length;
    const barArea = 110.0;
    final labelArea = 18 + MediaQuery.textScalerOf(context).scale(11) * 1.4;
    return SectionCard(
      title: 'This week',
      trailing: Text('${fmtMinutes(total)} · $hit/7 goals hit', style: const TextStyle(color: Palette.muted, fontSize: 12, fontWeight: FontWeight.w600)),
      child: SizedBox(
        height: barArea + labelArea,
        child: Stack(children: [
          if (dailyTarget > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: labelArea + barArea * (dailyTarget / top),
              child: Row(children: [
                Expanded(child: Container(height: 1, color: Palette.success.withValues(alpha: 0.45))),
                const SizedBox(width: 6),
                const Text('goal', style: TextStyle(fontSize: 10, color: Palette.success, fontWeight: FontWeight.w700)),
              ]),
            ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Tooltip(
                  message: '${DateFormat('EEE d MMM').format(days[i])}: ${fmtMinutes(mins[i])}',
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: mins[i] / top),
                      duration: Duration(milliseconds: 500 + i * 60),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Container(
                        width: 22,
                        height: (barArea * v).clamp(mins[i] > 0 ? 6.0 : 3.0, barArea),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: mins[i] == 0
                              ? null
                              : LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: dailyTarget > 0 && mins[i] >= dailyTarget ? Grads.emerald : [primary.withValues(alpha: 0.7), primary]),
                          color: mins[i] == 0 ? Palette.border : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: sameDate(days[i], s.today) ? primary : Colors.transparent, borderRadius: BorderRadius.circular(99)),
                      child: Text(DateFormat('E').format(days[i]).substring(0, 1),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: sameDate(days[i], s.today) ? Colors.white : Palette.muted)),
                    ),
                  ]),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

bool sameDate(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// The next few milestones that are due (overdue first), tickable without leaving the page.
class UpcomingMilestonesCard extends ConsumerWidget {
  const UpcomingMilestonesCard(this.s, {super.key});
  final Snapshot s;

  String _when(Milestone m) {
    final d = dayOnly(m.dueDate!);
    final diff = d.difference(s.today).inDays;
    if (diff < 0) return 'Overdue by ${-diff}d';
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff < 7) return DateFormat('EEEE').format(d);
    return fmtDate(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = {for (final g in s.goals.where((g) => !g.archived)) g.id};
    final list = s.milestones.where((m) => !m.done && m.dueDate != null && active.contains(m.goalId)).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    final repo = ref.read(repoProvider);
    return SectionCard(
      title: 'Upcoming milestones',
      child: list.isEmpty
          ? const Text('No milestones due. Add some to a day on the calendar.', style: TextStyle(color: Palette.muted))
          : Column(children: [
              for (final m in list.take(5))
                Builder(builder: (_) {
                  final overdue = dayOnly(m.dueDate!).isBefore(s.today);
                  final c = overdue ? Palette.danger : Theme.of(context).colorScheme.primary;
                  return InkWell(
                    borderRadius: BorderRadius.circular(Radii.sm),
                    onTap: () => showMilestoneDetail(context, m),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Checkbox(
                          value: false,
                          onChanged: (_) {
                            m.completedAt = nowMs();
                            repo.saveMilestone(m);
                          },
                        ),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            Text(goalTitleOf(s, m.goalId) ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 11.5)),
                          ]),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                          child: Text(_when(m), style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                  );
                }),
            ]),
    );
  }
}
