import 'package:flutter/material.dart';
import '../../core/colors/app_colors.dart';
import '../../core/services/day_status.dart';
import '../../core/services/snapshot.dart';
import 'calendar_item.dart';
import 'section_card.dart';

/// Month grid. Each day is tinted by how it went, and thin bars show which targets are running.
class CalendarMonthView extends StatelessWidget {
  const CalendarMonthView(this.focus, this.selected, this.items, this.s, this.compact, this.onSelect, {super.key});
  final DateTime focus, selected;
  final List<CalendarItem> items;
  final Snapshot s;
  final bool compact;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(focus.year, focus.month, 1);
    final start = first.subtract(Duration(days: first.weekday - 1));
    final weeks = ((first.weekday - 1 + DateUtils.getDaysInMonth(focus.year, focus.month)) / 7).ceil();
    return SectionCard(
      padding: const EdgeInsets.all(8),
      child: Column(children: [
        Row(children: [
          for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
            Expanded(
                child: Center(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(compact ? d[0] : d.toUpperCase(), style: TextStyle(color: d == 'Sat' || d == 'Sun' ? Palette.danger.withValues(alpha: 0.7) : Palette.muted, fontWeight: FontWeight.w800, fontSize: compact ? 12 : 11, letterSpacing: .6))))),
        ]),
        for (var w = 0; w < weeks; w++)
          Row(children: [
            for (var d = 0; d < 7; d++) Expanded(child: _cell(context, DateTime(start.year, start.month, start.day + w * 7 + d))),
          ]),
        const SizedBox(height: 10),
        const CalendarLegend(),
      ]),
    );
  }

  Widget _cell(BuildContext context, DateTime day) {
    final primary = Theme.of(context).colorScheme.primary;
    final inMonth = day.month == focus.month;
    final isToday = sameDay(day, s.today);
    final sel = sameDay(day, selected);
    final status = dayStatus(s, day);
    final color = dayStatusColor(status);
    final goals = goalsRunningOn(s, day);
    final deadline = isDeadlineDay(s, day);
    final titles = items.where((i) => (i.activity != null || i.milestone != null) && sameDay(i.when, day)).toList();
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final icon = switch (status) {
      DayStatus.done => Icons.check_circle_rounded,
      DayStatus.partial => Icons.timelapse_rounded,
      DayStatus.missed => Icons.cancel_rounded,
      DayStatus.logged => Icons.check_rounded,
      _ => null,
    };
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onSelect(day),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: (compact ? 36 : 44) + (compact ? 24 : 40) * scale,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: status == DayStatus.none ? (sel ? primary.withValues(alpha: 0.10) : null) : color.withValues(alpha: sel ? 0.26 : 0.14),
          border: Border.all(color: sel ? primary : (isToday ? primary.withValues(alpha: 0.6) : Palette.border.withValues(alpha: 0.7)), width: sel ? 2.2 : (isToday ? 1.6 : 1)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 4, 5, 10),
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('${day.day}',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: isToday ? primary : (inMonth ? null : Palette.muted.withValues(alpha: 0.5)))),
                      if (deadline) const Padding(padding: EdgeInsets.only(left: 3), child: Icon(Icons.flag_rounded, size: 12, color: Palette.danger)),
                      if (icon != null) Padding(padding: const EdgeInsets.only(left: 3), child: Icon(icon, size: 12, color: color)),
                    ]),
                  ),
                  if (!compact)
                    for (final i in titles.take(2))
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(i.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: i.isDone ? Palette.muted : null, decoration: i.isDone ? TextDecoration.lineThrough : null)),
                      ),
                ]),
              ),
            ),
          ),
          // One bar per running target, so you can see a target start, run and end.
          Positioned(
            left: 0,
            right: 0,
            bottom: 2,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final g in goals.take(3))
                Container(
                  height: 3,
                  margin: const EdgeInsets.only(top: 1.5),
                  decoration: BoxDecoration(
                    color: goalColor(s, g),
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(sameDay(day, g.startDate) ? 3 : 0),
                      right: Radius.circular(g.deadline != null && sameDay(day, g.deadline!) ? 3 : 0),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget chip(Widget mark, String text) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            mark,
            const SizedBox(width: 5),
            Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Palette.muted))),
          ]),
        );
    Widget box(Color c) => Container(width: 14, height: 14, decoration: BoxDecoration(color: c.withValues(alpha: 0.3), border: Border.all(color: c), borderRadius: BorderRadius.circular(4)));
    return Wrap(spacing: 14, runSpacing: 6, alignment: WrapAlignment.center, children: [
      chip(box(DayColors.done), 'All done'),
      chip(box(DayColors.partial), 'Partly done'),
      chip(box(DayColors.missed), 'Missed'),
      chip(box(DayColors.upcoming), 'Booked'),
      chip(box(DayColors.logged), 'Studied'),
      chip(Container(width: 18, height: 4, decoration: BoxDecoration(color: Palette.brand, borderRadius: BorderRadius.circular(3))), 'Target running'),
      chip(const Icon(Icons.flag_rounded, size: 14, color: Palette.danger), 'Due date'),
    ]);
  }
}
