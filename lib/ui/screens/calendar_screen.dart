import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/enums.dart';
import '../../core/models/goal.dart';
import '../../core/models/attachment.dart';
import '../../core/models/note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notes_service.dart';
import '../../core/services/day_status.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pickers.dart';
import '../../core/utils/responsive.dart';
import '../flows/activity_flow.dart';
import '../flows/day_plan_flow.dart';
import '../flows/goal_flow.dart';
import '../widgets/attachments_view.dart';
import '../widgets/calendar_day_list.dart';
import '../widgets/checklist_view.dart';
import '../widgets/calendar_item.dart';
import '../widgets/calendar_month_view.dart';
import '../widgets/empty_state.dart';
import '../widgets/new_action_scope.dart';
import '../widgets/page_layout.dart';
import '../widgets/progress_bar.dart';
import '../widgets/section_card.dart';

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
    return ref.watch(snapshotProvider).when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(e),
          data: (s) {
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
            final dayPanel = _DayPanel(key: ValueKey(selected), day: selected, items: items, s: s);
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
          },
        );
  }
}

class _DayPanel extends ConsumerWidget {
  const _DayPanel({super.key, required this.day, required this.items, required this.s});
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
      _DayNote(day: day),
      const SizedBox(height: 16),
      SectionCard(title: 'Logs, programs and files', child: AttachmentsView(parentType: Parent.day, parentId: key)),
    ]);
  }
}

class EmptyInline extends StatelessWidget {
  const EmptyInline({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(color: Palette.muted));
}

/// A free-text note for the day. Saved automatically as a normal note tagged with the date,
/// so it also shows up in the Notes tab.
class _DayNote extends ConsumerStatefulWidget {
  const _DayNote({required this.day});
  final DateTime day;
  @override
  ConsumerState<_DayNote> createState() => _DayNoteState();
}

class _DayNoteState extends ConsumerState<_DayNote> {
  final controller = TextEditingController();
  Note? note;
  Timer? _debounce;
  bool loaded = false, saved = false;

  String get tag => 'day-${DateFormat('yyyy-MM-dd').format(widget.day)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final found = await ref.read(repoProvider).notes(query: tag);
    if (!mounted) return;
    setState(() {
      note = found.where((n) => n.tagList.contains(tag)).firstOrNull;
      controller.text = note?.body ?? '';
      loaded = true;
    });
  }

  void _changed(String text) {
    saved = false;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => _save(text));
  }

  Future<void> _save(String text) async {
    final repo = ref.read(repoProvider);
    if (text.trim().isEmpty) {
      if (note != null) await repo.deleteNote(note!.id);
      note = null;
    } else {
      final n = note ?? Note(title: 'Notes · ${DateFormat('d MMM yyyy').format(widget.day)}', tags: tag);
      n.body = text;
      n.updatedAt = nowMs();
      await repo.saveNote(n);
      note = n;
    }
    if (mounted) setState(() => saved = true);
  }

  @override
  void dispose() {
    final pending = _debounce?.isActive ?? false;
    _debounce?.cancel();
    if (pending) {
      // Flush an edit that is still waiting so closing the page never loses text.
      final repo = ref.read(repoProvider);
      final text = controller.text;
      if (text.trim().isNotEmpty) {
        final n = note ?? Note(title: 'Notes · ${DateFormat('d MMM yyyy').format(widget.day)}', tags: tag);
        n.body = text;
        repo.saveNote(n);
      }
    }
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Notes for this day',
      trailing: saved ? const Text('Saved', style: TextStyle(color: Palette.success, fontSize: 12)) : null,
      child: TextField(
        controller: controller,
        enabled: loaded,
        minLines: 4,
        maxLines: 10,
        onChanged: _changed,
        decoration: const InputDecoration(hintText: 'What did you learn? Anything to remember?'),
      ),
    );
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
