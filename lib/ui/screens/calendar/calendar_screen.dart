import '../../components/attachments_panel.dart';
import '../../components/daily_goals.dart';
import '../../components/day_planner.dart';
import '../../components/target_card.dart';
import '../../flows/booking_flow.dart';
import '../../flows/task_flow.dart';
import '../../ui.dart';
import 'month_grid.dart';
import 'month_summary.dart';

/// The month with coloured days, and everything about the chosen day.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _day = Clock.today();
  late DateTime _month = DateTime(_day.year, _day.month);

  void _select(DateTime day) => setState(() {
    _day = day;
    _month = DateTime(day.year, day.month);
  });

  void _moveMonth(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Calendar',
    actions: [
      if (!context.isCompact)
        OutlinedButton.icon(
          onPressed: () => showTaskForm(context, due: _day),
          icon: const Icon(Icons.add_task_rounded, size: 18),
          label: const Text('Add task'),
        ),
      PrimaryAction(
        label: 'Book learning',
        onPressed: () => showBookingForm(context, day: _day),
      ),
    ],
    children: [
      LayoutBuilder(
        builder: (context, box) {
          final month = _monthCard(context);
          final summary = MonthSummary(month: _month);
          final extras = _DayExtras(key: ValueKey('x$_day'), day: _day);
          final plan = _DayPlan(key: ValueKey(_day), day: _day);
          return box.maxWidth < 860
              ? Stacked(children: [month, plan, extras, summary])
              : TwoColumns(
                  main: Stacked(children: [month, summary, extras]),
                  side: plan,
                );
        },
      ),
    ],
  );

  Widget _monthCard(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(10),
    child: Column(
      children: [
        _monthBar(context),
        const SizedBox(height: 6),
        AnimatedSize(
          duration: Motion.normal(context),
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: Motion.normal(context),
            child: MonthGrid(
              key: ValueKey(_month),
              month: _month,
              selected: _day,
              onSelected: _select,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const CalendarLegend(),
      ],
    ),
  );

  Widget _monthBar(BuildContext context) => Row(
    children: [
      const SizedBox(width: 6),
      Expanded(child: Text(Fmt.month(_month), style: context.text.titleLarge)),
      TextButton(
        onPressed: () => _select(Clock.today()),
        child: const Text('Today'),
      ),
      IconButton(
        tooltip: 'Previous month',
        onPressed: () => _moveMonth(-1),
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      IconButton(
        tooltip: 'Next month',
        onPressed: () => _moveMonth(1),
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );
}

/// What is planned on [day].
class _DayPlan extends StatelessWidget {
  const _DayPlan({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final status = store.statusOf(day);
    return Appear(
      child: Stacked(
        gap: 10,
        children: [
          Row(
            children: [
              ProgressRing(
                value: store.goalFraction(day),
                color: context.colors.success,
                child: Text('${day.day}', style: context.text.titleSmall),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.longDay(day), style: context.text.titleMedium),
                    Text(
                      '${Fmt.minutes(store.minutesOn(day))} studied of '
                      '${Fmt.minutes(store.plannedOn(day))} booked',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (status != DayStatus.none)
                Pill(status.label, color: context.dayColor(status)),
            ],
          ),
          DailyGoalsCard(day: day),
          DayTimeline(day: day),
          DayTasks(day: day),
          DayChecklistCard(day: day),
        ],
      ),
    );
  }
}

/// Note, attachments and running targets of [day].
class _DayExtras extends StatelessWidget {
  const _DayExtras({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final targets = context.watch<LearningStore>().targetsOn(day);
    return Stacked(
      children: [
        DayNoteCard(day: day),
        TitledCard(
          title: 'Attachments',
          children: [AttachmentsPanel(ownerId: 'day-${day.dayKey}')],
        ),
        if (targets.isNotEmpty) const SectionTitle('Targets running'),
        if (targets.isNotEmpty)
          TileGrid(
            minWidth: 300,
            children: [for (final t in targets) TargetCard(target: t)],
          ),
      ],
    );
  }
}
