import '../../ui.dart';

/// Study time and day results of one month.
class MonthSummary extends StatelessWidget {
  const MonthSummary({super.key, required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final length = DateTime(month.year, month.month + 1, 0).day;
    final days = [for (var i = 0; i < length; i++) month.plusDays(i)];
    final minutes = days.fold(0, (sum, d) => sum + store.minutesOn(d));
    final studied = days.where((d) => store.minutesOn(d) > 0).length;
    final statuses = days.map(store.statusOf).toList();
    int count(DayStatus s) => statuses.where((x) => x == s).length;
    return TitledCard(
      title: '${Fmt.month(month)} so far',
      children: [
        TileGrid(
          minWidth: 120,
          gap: 8,
          children: [
            _figure(context, Fmt.minutes(minutes), 'Studied', context.accent),
            _figure(context, '$studied', 'Study days', context.colors.info),
            _figure(
              context,
              '${count(DayStatus.done)}',
              'Days all done',
              context.colors.success,
            ),
            _figure(
              context,
              '${count(DayStatus.missed)}',
              'Days missed',
              context.colors.danger,
            ),
          ],
        ),
      ],
    );
  }

  Widget _figure(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          style: context.text.titleMedium!.copyWith(color: color),
        ),
        Text(label, maxLines: 1, style: context.text.labelSmall),
      ],
    ),
  );
}
