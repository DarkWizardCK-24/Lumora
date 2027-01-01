import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/enums.dart';
import '../../core/services/goal_analyzer.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/responsive.dart';
import '../flows/goal_flow.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_card.dart';
import '../widgets/new_action_scope.dart';
import '../widgets/page_layout.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});
  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  int filter = 0; // 0 all, 1 active, 2 needs attention, 3 completed

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(snapshotProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(e),
      data: (s) {
        final goals = s.goals.where((g) => g.status != GoalStatus.archived).toList()
          ..sort((a, b) => (a.deadline ?? DateTime(2999)).compareTo(b.deadline ?? DateTime(2999)));
        bool attention(g) => const {DeadlineStatus.atRisk, DeadlineStatus.unlikely, DeadlineStatus.passed}.contains(GoalAnalyzer.analyze(g, s).status);
        final active = goals.where((g) => g.status != GoalStatus.completed).toList();
        final done = goals.where((g) => g.status == GoalStatus.completed).toList();
        final risky = active.where(attention).toList();
        final shown = switch (filter) { 1 => active, 2 => risky, 3 => done, _ => goals };
        Widget stat(String label, int n, IconData icon, Color c, int idx) {
          final sel = filter == idx;
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: InkWell(
            borderRadius: BorderRadius.circular(Radii.md),
            onTap: () => setState(() => filter = idx),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: c.withValues(alpha: sel ? 0.16 : 0.07),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: sel ? c : c.withValues(alpha: 0.15), width: sel ? 1.6 : 1),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 20, color: c),
                const SizedBox(width: 8),
                Text('$n', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c)),
                const SizedBox(width: 6),
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
              ]),
            ),
          ));
        }

        return NewActionScope(
          onNew: () => editGoal(context, ref, s),
          child: PageBody(children: [
            PageHeader(
              title: 'My targets',
              subtitle: 'What you want to learn, and by when',
              actions: [
                FilledButton.icon(
                    onPressed: () => editGoal(context, ref, s),
                    icon: const Icon(Icons.add),
                    label: const Text('Set a target')),
              ],
            ),
            if (goals.isNotEmpty) ...[
              Wrap(spacing: 10, runSpacing: 10, children: [
                stat('All', goals.length, Icons.layers_rounded, Theme.of(context).colorScheme.primary, 0),
                stat('Active', active.length, Icons.play_circle_outline_rounded, Palette.brandBlue, 1),
                stat('Needs attention', risky.length, Icons.warning_amber_rounded, Palette.warning, 2),
                stat('Completed', done.length, Icons.check_circle_outline_rounded, Palette.success, 3),
              ]),
              const SizedBox(height: 16),
            ],
            if (goals.isEmpty)
              SizedBox(
                height: 320,
                child: EmptyState(
                    icon: Icons.flag_outlined,
                    title: 'No targets yet',
                    message: 'Set a target with a finish date. Then book learning time for it on the calendar.',
                    action: FilledButton(onPressed: () => editGoal(context, ref, s), child: const Text('Set a target'))),
              )
            else if (shown.isEmpty)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Nothing here yet.', style: TextStyle(color: Palette.muted))))
            else
              AdaptiveGrid(minTile: 260, maxColumns: 4, children: [for (final g in shown) GoalCard(g, s)]),
          ]),
        );
      },
    );
  }
}
