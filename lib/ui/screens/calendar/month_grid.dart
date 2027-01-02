import '../../ui.dart';

/// One month: each day coloured by its status, with a bar per running target.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.selected,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final first = month.startOfWeek;
    final last = DateTime(month.year, month.month + 1, 0);
    final weeks = (first.daysUntil(last) + 7) ~/ 7;
    final end = first.plusDays(weeks * 7 - 1);
    // One lane per target, so a bar stays on the same line all month.
    final lanes = store.activeTargets
        .where((t) => !t.start.isAfter(end) && !t.due.isBefore(first))
        .take(_DayCell.maxBars)
        .toList();
    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth > 560;
        return Column(
          children: [
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      Fmt.weekday(first.plusDays(i)),
                      textAlign: TextAlign.center,
                      style: context.text.labelSmall,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var w = 0; w < weeks; w++)
              Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: _DayCell(
                        day: first.plusDays(w * 7 + d),
                        store: store,
                        lanes: lanes,
                        month: month.month,
                        selected: selected,
                        roomy: roomy,
                        onSelected: onSelected,
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.store,
    required this.lanes,
    required this.month,
    required this.selected,
    required this.roomy,
    required this.onSelected,
  });

  final DateTime day;
  final LearningStore store;
  final List<Target> lanes;
  final int month;
  final DateTime selected;
  final bool roomy;
  final ValueChanged<DateTime> onSelected;

  static const maxBars = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = store.statusOf(day);
    final tone = context.dayColor(status);
    final isSelected = day.isSameDay(selected);
    final isToday = day.isSameDay(Clock.today());
    final dueTasks = store.tasks.all
        .where((t) => !t.isDone && (t.due?.isSameDay(day) ?? false))
        .length;
    final hasNote = !(store.noteOf(day)?.isEmpty ?? true);
    return Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label: [
        Fmt.longDay(day),
        if (status != DayStatus.none) status.label,
        if (dueTasks > 0) '$dueTasks tasks due',
        for (final t in lanes)
          if (t.due.isSameDay(day)) '${t.title} is due',
      ].join(', '),
      child: Opacity(
        opacity: day.month == month ? 1 : 0.4,
        child: InkWell(
          onTap: () => onSelected(day),
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: roomy ? 92 : 58,
            child: Column(
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: Motion.quick(context),
                    width: double.infinity,
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: status == DayStatus.none
                          ? c.canvas
                          : tone.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        width: 1.8,
                        color: isSelected
                            ? context.colors.mark
                            : Colors.transparent,
                      ),
                    ),
                    child: _content(
                      context,
                      status,
                      isToday,
                      dueTasks,
                      hasNote,
                    ),
                  ),
                ),
                SizedBox(
                  height: maxBars * 4,
                  child: Column(
                    children: [
                      for (final t in lanes)
                        t.runsOn(day)
                            ? _bar(context, t)
                            : const SizedBox(height: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    DayStatus status,
    bool isToday,
    int dueTasks,
    bool hasNote,
  ) {
    final marks = [
      if (dueTasks > 0)
        Icon(Icons.task_alt_rounded, size: 11, color: context.colors.warning),
      if (hasNote)
        Icon(
          Icons.sticky_note_2_rounded,
          size: 11,
          color: context.colors.inkSoft,
        ),
    ];
    final number = Text(
      '${day.day}',
      style: context.text.labelLarge!.copyWith(
        fontSize: 13,
        color: isToday ? context.accent : null,
        fontWeight: isToday ? FontWeight.w700 : null,
      ),
    );
    final minutes = store.minutesOn(day);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              number,
              if (marks.isNotEmpty) const SizedBox(width: 3),
              ...marks,
            ],
          ),
          if (roomy && minutes > 0)
            Text(Fmt.minutes(minutes), style: context.text.labelSmall)
          else if (roomy && status != DayStatus.none)
            Text(status.label, style: context.text.labelSmall),
        ],
      ),
    );
  }

  /// Part of a target's bar. The ends are rounded.
  Widget _bar(BuildContext context, Target target) {
    final isStart = target.start.isSameDay(day);
    final isDue = target.due.isSameDay(day);
    return Container(
      height: 3,
      margin: EdgeInsets.only(
        bottom: 1,
        left: isStart ? 4 : 0,
        right: isDue ? 4 : 0,
      ),
      decoration: BoxDecoration(
        color: labelColor(target.colorIndex),
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(isStart ? 3 : 0),
          right: Radius.circular(isDue ? 3 : 0),
        ),
      ),
    );
  }
}

/// What the colours and marks mean.
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 6,
    children: [
      for (final status in DayStatus.values.skip(1))
        _entry(
          context,
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: context.dayColor(status),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          status.label,
        ),
      _entry(
        context,
        Icon(Icons.task_alt_rounded, size: 12, color: context.colors.warning),
        'Task due',
      ),
      _entry(
        context,
        Container(width: 14, height: 3, color: context.colors.inkSoft),
        'Target running',
      ),
    ],
  );

  Widget _entry(BuildContext context, Widget mark, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      mark,
      const SizedBox(width: 5),
      Text(label, style: context.text.labelSmall),
    ],
  );
}
