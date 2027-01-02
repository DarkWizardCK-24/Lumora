import '../../flows/booking_flow.dart';
import '../../ui.dart';

/// Study time of the last week for a target, and its next sessions.
class TargetSessions extends StatelessWidget {
  const TargetSessions({super.key, required this.target});

  final Target target;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final today = Clock.today();
    final week = [for (var i = 6; i >= 0; i--) today.plusDays(-i)];
    final next =
        store.bookings.all
            .where(
              (b) =>
                  b.targetId == target.id &&
                  b.status == BookingStatus.planned &&
                  !b.date.isBefore(today),
            )
            .toList()
          ..sort((a, b) {
            final byDay = a.date.compareTo(b.date);
            return byDay != 0 ? byDay : a.startMinute.compareTo(b.startMinute);
          });
    return TitledCard(
      title: 'Study sessions',
      trailing: IconButton(
        tooltip: 'Book learning',
        onPressed: () => showBookingForm(context, targetId: target.id),
        icon: const Icon(Icons.add_rounded, size: 22),
      ),
      children: [
        MiniBars(
          values: [for (final d in week) store.minutesForOn(target, d)],
          labels: week.map(Fmt.weekday).toList(),
          format: Fmt.minutes,
          color: labelColor(target.colorIndex),
          height: 56,
        ),
        const SizedBox(height: 10),
        if (next.isEmpty)
          Text('No session booked yet.', style: context.text.bodySmall),
        for (final b in next.take(3))
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showBookingForm(context, booking: b),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      b.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${Fmt.relativeDay(b.date)}, '
                    '${Fmt.timeOfDay(b.startMinute)}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
