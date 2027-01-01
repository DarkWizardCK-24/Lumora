import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/services/goal_analyzer.dart';
import '../../core/services/snapshot.dart';
import '../../core/services/streak_engine.dart';
import '../../core/utils/format.dart';
import '../../core/utils/responsive.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_progress_list.dart';
import '../widgets/kpi_card.dart';
import '../widgets/page_layout.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_card.dart';
import '../widgets/today_plan_card.dart';

/// "Today": what to learn now, four numbers that matter, and your targets.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(snapshotProvider).when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(e),
          data: (s) => _Today(s),
        );
  }
}

class _Today extends ConsumerWidget {
  const _Today(this.s);
  final Snapshot s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = Responsive.isCompact(context);
    final settings = ref.watch(settingsProvider);
    final analyses = [
      for (final g in s.goals.where((g) => !g.archived && g.status != GoalStatus.archived && g.status != GoalStatus.completed))
        GoalAnalyzer.analyze(g, s)
    ];
    final gap = SizedBox(height: compact ? 14 : 20);
    final empty = s.goals.isEmpty && s.activities.isEmpty;

    final todayMin = s.minutesOn(s.today);
    final weekStart = s.today.subtract(Duration(days: s.today.weekday - 1));
    final weekMin = s.minutesBetween(weekStart, weekStart.add(const Duration(days: 7)));
    final streak = StreakEngine.compute(s).current;
    final tomorrow = s.today.add(const Duration(days: 1));
    final booked = s.activities.where((a) => !a.start.isBefore(s.today) && a.start.isBefore(tomorrow) && a.status != 'skipped').toList();
    final doneCount = booked.where((a) => a.done).length;

    final kpis = AdaptiveGrid(
      minTile: compact ? 150 : 210,
      maxColumns: 4,
      minColumns: 2,
      spacing: compact ? 12 : 16,
      children: [
        KpiCard(
            label: 'Today',
            value: todayMin,
            suffix: ' min',
            footer: 'Goal ${fmtMinutes(settings.dailyTargetMinutes)}',
            icon: Icons.bolt_rounded,
            colors: Grads.brand,
            onTap: () => context.go('/calendar?day=${DateFormat('yyyy-MM-dd').format(s.today)}')),
        KpiCard(
            label: 'This week',
            value: weekMin / 60,
            decimals: 1,
            suffix: ' h',
            footer: 'of ${fmtHours(settings.dailyTargetMinutes * 7)} h target',
            icon: Icons.date_range_rounded,
            colors: Grads.emerald,
            onTap: () => context.go('/calendar')),
        KpiCard(
            label: 'Streak',
            value: streak,
            suffix: streak == 1 ? ' day' : ' days',
            footer: 'See your days',
            icon: Icons.local_fire_department_rounded,
            colors: Grads.orange,
            onTap: () => context.go('/calendar')),
        KpiCard(
            label: 'Targets',
            value: analyses.length,
            footer: analyses.isEmpty ? 'Set your first' : 'in progress',
            icon: Icons.flag_rounded,
            colors: Grads.violet,
            onTap: () => context.go('/goals')),
      ],
    );

    final hero = _Hero(
      greeting: _greeting(settings.profileName),
      date: DateFormat('EEEE, d MMMM').format(s.now),
      progress: settings.dailyTargetMinutes <= 0 ? 0 : todayMin / settings.dailyTargetMinutes,
      summary: booked.isEmpty
          ? 'Nothing booked yet. Plan something small for today.'
          : '$doneCount of ${booked.length} learnings done today',
      streak: streak,
      next: _nextUp(booked),
      compact: compact,
    );

    final plan = TodayPlanCard(s);
    final week = WeekActivityCard(s, dailyTarget: settings.dailyTargetMinutes);
    final upcoming = UpcomingMilestonesCard(s);
    final targets = SectionCard(
      title: 'My targets',
      trailing: TextButton(onPressed: () => context.go('/goals'), child: const Text('See all')),
      child: analyses.isEmpty
          ? const Text('No targets yet. Set one to see if you are on track.')
          : GoalProgressList(analyses),
    );

    return PageBody(children: [
      FadeSlideIn(child: hero),
      gap,
      if (empty) ...[FadeSlideIn(delay: const Duration(milliseconds: 80), child: _StartHere()), gap],
      FadeSlideIn(delay: const Duration(milliseconds: 120), child: kpis),
      gap,
      FadeSlideIn(
        delay: const Duration(milliseconds: 220),
        child: compact
            ? Column(children: [plan, gap, week, gap, upcoming, gap, targets])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(children: [plan, gap, upcoming])),
                const SizedBox(width: 16),
                Expanded(child: Column(children: [week, gap, targets])),
              ]),
      ),
      gap,
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
            onPressed: () => context.go('/more'),
            icon: const Icon(Icons.apps_rounded),
            label: const Text('More tools: flashcards, coding, progress')),
      ),
    ]);
  }

  String? _nextUp(List activities) {
    final pending = activities.where((a) => !a.done).toList()..sort((a, b) => a.plannedStart.compareTo(b.plannedStart));
    if (pending.isEmpty) return null;
    final a = pending.first;
    return 'Next up: ${a.title} · ${DateFormat.jm().format(a.start)}';
  }

  String _greeting(String name) {
    final h = s.now.hour;
    final g = h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening';
    return name.isEmpty ? g : '$g, $name';
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.greeting, required this.date, required this.progress, required this.summary, required this.compact, this.streak = 0, this.next});
  final String greeting, date, summary;
  final int streak;
  final String? next;
  final double progress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).clamp(0, 999).round();
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(compact ? 18 : 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3730A3), Color(0xFF4F46E5), Color(0xFF4169E1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Palette.brand.withValues(alpha: 0.30), blurRadius: 26, offset: const Offset(0, 12))],
      ),
      child: Stack(children: [
        Positioned(right: -40, top: -50, child: _Orb(170, 0.10)),
        Positioned(right: 70, bottom: -70, child: _Orb(130, 0.07)),
        Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: compact ? 21 : 27)),
            const SizedBox(height: 2),
            Text(date, style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            const SizedBox(height: 10),
            Text(summary, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            if (next != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(next!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5))),
            if (streak > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.local_fire_department_rounded, size: 15, color: Color(0xFFFFC857)),
                    const SizedBox(width: 4),
                    Flexible(child: Text('$streak day streak', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Palette.brand),
                  onPressed: () => context.go('/sessions'),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start learning')),
              OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                  onPressed: () => context.go('/calendar?new=1'),
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('Book a learning')),
            ]),
          ]),
        ),
        const SizedBox(width: 12),
        ProgressRing(
          value: progress,
          size: compact ? 84 : 116,
          stroke: compact ? 9 : 12,
          color: Colors.white,
          child: Padding(
            padding: EdgeInsets.all(compact ? 12 : 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$pct%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: compact ? 18 : 24)),
                Text('of daily goal', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: compact ? 9 : 11)),
              ]),
            ),
          ),
        ),
      ]),
      ]),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb(this.size, this.alpha);
  final double size, alpha;
  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)));
}

/// Shown only on an empty account: two steps, no more.
class _StartHere extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Start here',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('1. Set a target: what you want to learn and by when.\n2. Book learning time for it on the calendar.'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
              onPressed: () => context.go('/goals?new=1'), icon: const Icon(Icons.flag_outlined), label: const Text('Set a target')),
          OutlinedButton.icon(
              onPressed: () => context.go('/calendar?new=1'),
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Book a learning')),
        ]),
      ]),
    );
  }
}
