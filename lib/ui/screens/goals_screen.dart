import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/enums.dart';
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

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(snapshotProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(e),
      data: (s) {
        final goals = s.goals.where((g) => g.status != GoalStatus.archived).toList()
          ..sort((a, b) => (a.deadline ?? DateTime(2999)).compareTo(b.deadline ?? DateTime(2999)));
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
            const SizedBox(height: 16),
            if (goals.isEmpty)
              SizedBox(
                height: 320,
                child: EmptyState(
                    icon: Icons.flag_outlined,
                    title: 'No targets yet',
                    message: 'Set a target with a finish date. Then book learning time for it on the calendar.',
                    action: FilledButton(onPressed: () => editGoal(context, ref, s), child: const Text('Set a target'))),
              )
            else
              AdaptiveGrid(minTile: 320, maxColumns: 3, children: [for (final g in goals) GoalCard(g, s)]),
          ]),
        );
      },
    );
  }
}
