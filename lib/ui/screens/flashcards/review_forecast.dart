import '../../ui.dart';

/// How many cards come back in the next week, and how well they stick.
class ReviewForecast extends StatelessWidget {
  const ReviewForecast({super.key});

  /// From this interval on, a card counts as learned.
  static const _learnedAfterDays = 21;

  @override
  Widget build(BuildContext context) {
    final cards = context.watch<LearningStore>().cards.all;
    final today = Clock.today();
    final week = [for (var i = 0; i < 7; i++) today.plusDays(i)];
    final fresh = cards.where((c) => c.repetitions == 0).length;
    final learned = cards
        .where((c) => c.repetitions > 0 && c.interval >= _learnedAfterDays)
        .length;
    final learning = cards.length - fresh - learned;
    final total = cards.isEmpty ? 1 : cards.length;
    return Stacked(
      children: [
        TitledCard(
          title: 'Reviews this week',
          caption: 'Cards that come back in the next 7 days.',
          children: [
            MiniBars(
              values: [
                for (final (i, d) in week.indexed)
                  cards
                      .where(
                        (c) =>
                            c.due.isSameDay(d) ||
                            (i == 0 && c.due.isBefore(today)),
                      )
                      .length,
              ],
              labels: week.map(Fmt.weekday).toList(),
              format: (v) => '$v',
            ),
          ],
        ),
        TitledCard(
          title: 'How well they stick',
          children: [
            BarRow(
              label: 'New',
              value: '$fresh',
              fraction: fresh / total,
              color: context.colors.info,
            ),
            BarRow(
              label: 'Learning',
              value: '$learning',
              fraction: learning / total,
              color: context.colors.warning,
            ),
            BarRow(
              label: 'Learned',
              value: '$learned',
              fraction: learned / total,
              color: context.colors.success,
            ),
          ],
        ),
      ],
    );
  }
}
