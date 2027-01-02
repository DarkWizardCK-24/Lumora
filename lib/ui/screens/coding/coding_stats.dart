import '../../ui.dart';

/// Results per difficulty, and what comes back when.
class CodingStats extends StatelessWidget {
  const CodingStats({super.key});

  @override
  Widget build(BuildContext context) {
    final problems = context.watch<LearningStore>().problems.all;
    final today = Clock.today();
    final upcoming =
        problems.where((p) => p.nextReview?.isAfter(today) ?? false).toList()
          ..sort((a, b) => a.nextReview!.compareTo(b.nextReview!));
    final minutes = problems.fold(0, (sum, p) => sum + p.minutes);
    return Stacked(
      children: [
        TitledCard(
          title: 'Solved without help',
          caption: problems.isEmpty
              ? null
              : '${Fmt.minutes(minutes ~/ problems.length)} per problem on '
                    'average.',
          children: [
            for (final d in Difficulty.values) _row(context, problems, d),
          ],
        ),
        TitledCard(
          title: 'Next revisions',
          children: [
            if (upcoming.isEmpty)
              Text(
                'Problems you log come back here after a day.',
                style: context.text.bodySmall,
              ),
            for (final p in upcoming.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(Fmt.relativeDay(p.nextReview!)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    Iterable<CodingProblem> problems,
    Difficulty difficulty,
  ) {
    final all = problems.where((p) => p.difficulty == difficulty);
    final solved = all.where((p) => p.result == SolveResult.solved).length;
    return BarRow(
      label: difficulty.label,
      value: '$solved/${all.length}',
      fraction: all.isEmpty ? 0 : solved / all.length,
      color: switch (difficulty) {
        Difficulty.easy => context.colors.success,
        Difficulty.medium => context.colors.warning,
        Difficulty.hard => context.colors.danger,
      },
    );
  }
}
