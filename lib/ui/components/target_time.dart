import '../ui.dart';

/// Where the study hours went, per target.
class TargetTime extends StatelessWidget {
  const TargetTime({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final rows = [
      for (final t in store.targets.all)
        (target: t, minutes: store.minutesFor(t)),
    ]..sort((a, b) => b.minutes.compareTo(a.minutes));
    final most = rows.isEmpty || rows.first.minutes == 0
        ? 1
        : rows.first.minutes;
    return TitledCard(
      title: 'Time per target',
      children: [
        if (rows.isEmpty)
          Text(
            'Set a target to see where your time goes.',
            style: context.text.bodySmall,
          ),
        for (final row in rows.take(6))
          BarRow(
            label: row.target.title,
            value: Fmt.minutes(row.minutes),
            fraction: row.minutes / most,
            color: labelColor(row.target.colorIndex),
          ),
      ],
    );
  }
}
