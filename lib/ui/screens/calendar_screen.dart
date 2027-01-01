import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pickers.dart';
import '../../core/utils/responsive.dart';
import '../flows/activity_flow.dart';
import '../widgets/calendar_item.dart';
import '../widgets/calendar_month_view.dart';
import '../widgets/empty_state.dart';
import '../widgets/new_action_scope.dart';
import '../widgets/page_layout.dart';
import '../widgets/calendar_day_panel.dart';

/// One simple page: pick a day, see what is booked, book learning, set a target, jot a note.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime selected = dayOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    // Links such as /calendar?day=2026-12-16 (from the Today cards) open on that day.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final raw = GoRouterState.of(context).uri.queryParameters['day'];
      final d = raw == null ? null : DateTime.tryParse(raw);
      if (d != null) {
        setState(() {
          selected = dayOnly(d);
          month = DateTime(d.year, d.month, 1);
        });
      }
    });
  }

  List<CalendarItem> _items(Snapshot s) => [
        for (final a in s.activities)
          CalendarItem(a.start, a.title, a.done || a.status == 'skipped' ? Palette.muted : Theme.of(context).colorScheme.primary,
              a.done ? Icons.check_circle : Icons.circle_outlined,
              activity: a, sub: '${DateFormat.jm().format(a.start)} · ${fmtMinutes(a.plannedMinutes)}${a.status == 'skipped' ? ' · Skipped' : ''}'),
        for (final m in s.milestones.where((m) => m.dueDate != null && s.goals.any((g) => g.id == m.goalId && !g.archived)))
          CalendarItem(m.dueDate!, m.title, m.done ? Palette.success : Palette.warning, Icons.flag_circle_outlined,
              milestone: m, sub: 'Milestone · ${goalTitleOf(s, m.goalId) ?? ''}'),
        for (final g in s.goals.where((g) => g.deadline != null && g.status != GoalStatus.completed && !g.archived))
          CalendarItem(g.deadline!, 'Due: ${g.title}', Palette.danger, Icons.flag_rounded, sub: 'Target due date'),
      ];

  void _goMonth(int dir) => setState(() => month = DateTime(month.year, month.month + dir, 1));

  @override
  Widget build(BuildContext context) {
    return ref.watch(snapshotProvider).view((s) {
      final compact = Responsive.isCompact(context);
      final items = _items(s);
      final calendar = Column(children: [
        Row(children: [
          IconButton.outlined(tooltip: 'Previous month', onPressed: () => _goMonth(-1), icon: const Icon(Icons.chevron_left)),
          const SizedBox(width: 8),
          IconButton.outlined(tooltip: 'Next month', onPressed: () => _goMonth(1), icon: const Icon(Icons.chevron_right)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(DateFormat('MMMM yyyy').format(month),
                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4))),
          IconButton.outlined(
              tooltip: 'Go to today',
              onPressed: () => setState(() {
                    selected = dayOnly(DateTime.now());
                    month = DateTime(selected.year, selected.month, 1);
                  }),
              icon: const Icon(Icons.today_rounded)),
        ]),
        const SizedBox(height: 12),
        CalendarMonthView(month, selected, items, s, compact, (d) => setState(() {
              selected = d;
              month = DateTime(d.year, d.month, 1);
            })),
      ]);
      final dayPanel = CalendarDayPanel(key: ValueKey(selected), day: selected, items: items, s: s);
      return NewActionScope(
        onNew: () => editActivity(context, ref, s, day: selected),
        child: PageBody(children: [
          const PageHeader(title: 'Calendar', subtitle: 'Tap a day to plan it. Green is done, red is missed.'),
          if (compact) ...[calendar, const SizedBox(height: 16), dayPanel]
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 3, child: calendar),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: dayPanel),
            ]),
        ]),
      );
    });
  }
}
