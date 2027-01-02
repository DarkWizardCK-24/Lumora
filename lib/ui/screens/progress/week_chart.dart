import 'dart:math';

import '../../ui.dart';

/// Booked and studied time for each day of a week.
class WeekChart extends StatelessWidget {
  const WeekChart({super.key, required this.monday, required this.onMove});

  final DateTime monday;

  /// Called with -1 or 1 to change the week.
  final ValueChanged<int> onMove;

  static const _height = 150.0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final days = [for (var i = 0; i < 7; i++) monday.plusDays(i)];
    final planned = days.map(store.plannedOn).toList();
    final actual = days.map(store.minutesOn).toList();
    final top = [60, ...planned, ...actual].reduce(max);
    int sum(List<int> v) => v.fold(0, (a, b) => a + b);
    final isThisWeek = monday.isSameDay(Clock.today().startOfWeek);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            isThisWeek
                ? 'This week'
                : '${Fmt.day(monday)} to ${Fmt.day(monday.plusDays(6))}',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () => onMove(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: isThisWeek ? null : () => onMove(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _legend(context, _plannedColor(context), 'Booked', sum(planned)),
              _legend(context, context.colors.mark, 'Studied', sum(actual)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, day) in days.indexed)
                Expanded(
                  child: Tooltip(
                    message:
                        '${Fmt.longDay(day)}\n'
                        'Booked ${Fmt.minutes(planned[i])}, '
                        'studied ${Fmt.minutes(actual[i])}',
                    child: Column(
                      children: [
                        SizedBox(
                          height: _height,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _bar(
                                context,
                                planned[i] / top,
                                _plannedColor(context),
                              ),
                              const SizedBox(width: 2),
                              _bar(
                                context,
                                actual[i] / top,
                                context.colors.mark,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          Fmt.weekday(day),
                          style: context.text.labelSmall!.copyWith(
                            color: day.isSameDay(Clock.today())
                                ? context.accent
                                : null,
                          ),
                        ),
                        Text(
                          actual[i] == 0 ? '' : Fmt.minutes(actual[i]),
                          maxLines: 1,
                          style: context.text.labelSmall!.copyWith(
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color _plannedColor(BuildContext context) =>
      context.colors.mark.withValues(alpha: 0.3);

  Widget _bar(BuildContext context, double fraction, Color color) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction),
        duration: Motion.slow(context),
        curve: Motion.curve,
        builder: (context, v, _) => Container(
          width: 12,
          height: fraction == 0 ? 2 : max(4, _height * v),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
      );

  Widget _legend(BuildContext context, Color color, String label, int total) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text('$label ${Fmt.minutes(total)}', style: context.text.labelMedium),
        ],
      );
}
