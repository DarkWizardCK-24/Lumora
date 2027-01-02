import '../../ui.dart';

/// A square per day, darker for more of the daily goal.
class ActivityMap extends StatelessWidget {
  const ActivityMap({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Activity'),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, box) {
              const gap = 4.0;
              final weeks = (box.maxWidth / 24).floor().clamp(10, 26);
              final size = ((box.maxWidth - gap * (weeks - 1)) / weeks)
                  .floorToDouble()
                  .clamp(8.0, 24.0);
              final start = Clock.today().startOfWeek.plusDays(
                -7 * (weeks - 1),
              );
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var w = 0; w < weeks; w++)
                    Column(
                      children: [
                        for (var d = 0; d < 7; d++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: gap),
                            child: _square(
                              context,
                              store,
                              start.plusDays(w * 7 + d),
                              size,
                            ),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Darker squares are closer to your daily goal of '
            '${Fmt.minutes(store.settings.dailyGoalMinutes)}.',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _square(
    BuildContext context,
    LearningStore store,
    DateTime day,
    double size,
  ) {
    if (day.isAfter(Clock.today())) return SizedBox.square(dimension: size);
    final fraction = store.goalFraction(day);
    return Tooltip(
      message: '${Fmt.day(day)}: ${Fmt.minutes(store.minutesOn(day))}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fraction == 0
              ? context.colors.sunken
              : context.colors.success.withValues(
                  alpha: 0.25 + 0.75 * fraction,
                ),
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
      ),
    );
  }
}
