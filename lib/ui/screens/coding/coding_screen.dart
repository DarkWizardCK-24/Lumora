import '../../components/action_menu.dart';
import '../../flows/coding_flow.dart';
import '../../ui.dart';
import 'coding_stats.dart';

/// Solved and unsolved coding problems, with the revision queue on top.
class CodingScreen extends StatefulWidget {
  const CodingScreen({super.key});

  @override
  State<CodingScreen> createState() => _CodingScreenState();
}

class _CodingScreenState extends State<CodingScreen> {
  Difficulty? _difficulty;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final due = store.dueProblems;
    final all = store.problems.all.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final shown = [
      for (final p in all)
        if (_difficulty == null || p.difficulty == _difficulty) p,
    ];
    final solved = all.where((p) => p.result == SolveResult.solved).length;
    return AppPage(
      title: 'Coding practice',
      subtitle: '$solved of ${all.length} solved without help',
      actions: [
        PrimaryAction(
          label: 'Log a problem',
          onPressed: () => showProblemForm(context),
        ),
      ],
      children: [
        TwoColumns(
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (due.isNotEmpty) ...[
                _RevisionQueue(due),
                const SizedBox(height: 12),
              ],
              if (all.isEmpty)
                Intro(
                  icon: Icons.code_rounded,
                  title: 'No problems logged',
                  message:
                      'Log what you solve. Lumora brings each one back after '
                      '1, 3, 7, 14 and 30 days.',
                  action: 'Log a problem',
                  onAction: () => showProblemForm(context),
                  steps: const [
                    (
                      icon: Icons.code_rounded,
                      title: 'Log a problem',
                      text: 'Keep the time, your approach and the code.',
                    ),
                    (
                      icon: Icons.replay_rounded,
                      title: 'Solve it again',
                      text: 'It returns after 1, 3, 7, 14 and 30 days.',
                    ),
                    (
                      icon: Icons.trending_up_rounded,
                      title: 'Watch yourself improve',
                      text: 'See how many you solve without help.',
                    ),
                  ],
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ChoiceChips<Difficulty?>(
                    values: const [null, ...Difficulty.values],
                    selected: _difficulty,
                    label: (d) => d?.label ?? 'All',
                    onSelected: (d) => setState(() => _difficulty = d),
                  ),
                ),
              for (final p in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ProblemCard(key: ValueKey(p.id), problem: p),
                ),
            ],
          ),
          side: const CodingStats(),
        ),
      ],
    );
  }
}

class _RevisionQueue extends StatelessWidget {
  const _RevisionQueue(this.problems);

  final List<CodingProblem> problems;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
      borderColor: context.accent.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('Solve again today', count: '${problems.length}'),
          for (final p in problems)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(p.title, style: context.text.titleSmall),
                  ),
                  TextButton(
                    onPressed: () => store.reviseProblem(p, solved: false),
                    child: const Text('Struggled'),
                  ),
                  const SizedBox(width: 4),
                  OutlinedButton(
                    onPressed: () => store.reviseProblem(p, solved: true),
                    child: const Text('Solved it'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProblemCard extends StatefulWidget {
  const _ProblemCard({super.key, required this.problem});

  final CodingProblem problem;

  @override
  State<_ProblemCard> createState() => _ProblemCardState();
}

class _ProblemCardState extends State<_ProblemCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final c = context.colors;
    final p = widget.problem;
    final (icon, tone) = switch (p.result) {
      SolveResult.solved => (Icons.check_rounded, c.success),
      SolveResult.withHelp => (Icons.lightbulb_outline_rounded, c.warning),
      SolveResult.unsolved => (Icons.close_rounded, c.danger),
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 8, 2, 8),
      onTap: () => setState(() => _open = !_open),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(icon, color: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title, style: context.text.titleSmall),
                    Text(
                      [
                        if (p.platform.isNotEmpty) p.platform,
                        p.result.label,
                        Fmt.minutes(p.minutes),
                        Fmt.relativeDay(p.date),
                      ].join('  ·  '),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Pill(
                p.difficulty.label,
                color: switch (p.difficulty) {
                  Difficulty.easy => c.success,
                  Difficulty.medium => c.warning,
                  Difficulty.hard => c.danger,
                },
              ),
              ActionMenu([
                menuAction(
                  Icons.edit_outlined,
                  'Edit',
                  () => showProblemForm(context, problem: p),
                ),
                menuAction(Icons.delete_outline_rounded, 'Delete', () {
                  store.problems.delete(p);
                  context.showMessage(
                    'Problem deleted.',
                    action: 'Undo',
                    onAction: () => store.problems.save(p),
                  );
                }, danger: true),
              ]),
            ],
          ),
          AnimatedSize(
            duration: Motion.normal(context),
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 10, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          p.approach.isEmpty
                              ? 'No approach written down.'
                              : p.approach,
                          style: context.text.bodyMedium,
                        ),
                        if (p.code.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          CodeView(code: p.code, language: p.language),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
