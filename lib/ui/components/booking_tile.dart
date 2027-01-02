import '../flows/booking_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

/// A booking on the day timeline: time, node and card.
class BookingTile extends StatelessWidget {
  const BookingTile({
    super.key,
    required this.booking,
    required this.isFirst,
    required this.isLast,
    this.afterDone = false,
  });

  final Booking booking;
  final bool isFirst;
  final bool isLast;

  /// Whether the booking before this one is done.
  final bool afterDone;

  Future<void> _toggle(BuildContext context) async {
    final store = context.read<LearningStore>();
    final goalBefore = store.goalFraction(booking.date) >= 1;
    await store.toggleBooking(booking);
    final goalNow = store.goalFraction(booking.date) >= 1;
    if (context.mounted && !goalBefore && goalNow) celebrate(context);
  }

  Future<void> _delete(BuildContext context) async {
    final store = context.read<LearningStore>();
    final rest = store.restOfSeries(booking);
    var removing = [booking];
    if (rest.length > 1) {
      final all = await showPanel<bool>(
        context,
        title: 'Delete a repeating booking',
        child: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Only this one'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('This and ${rest.length - 1} later ones'),
              ),
            ],
          ),
        ),
      );
      if (all == null) return;
      if (all) removing = rest;
    }
    await store.bookings.deleteAll(removing);
    if (!context.mounted) return;
    context.showMessage(
      removing.length == 1
          ? 'Booking deleted.'
          : '${removing.length} bookings deleted.',
      action: 'Undo',
      onAction: () => store.bookings.saveAll(removing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final target = store.targets[booking.targetId];
    final tone = target == null
        ? context.accent
        : labelColor(target.colorIndex);
    final minute = Clock.now().hour * 60 + Clock.now().minute;
    final isNow =
        booking.date.isSameDay(Clock.today()) &&
        booking.status == BookingStatus.planned &&
        minute >= booking.startMinute &&
        minute < booking.startMinute + booking.duration;
    return TimelineEntry(
      isFirst: isFirst,
      isLast: isLast,
      passed: booking.isDone,
      previousPassed: afterDone,
      leading: Text(
        Fmt.timeOfDay(booking.startMinute),
        style: context.text.labelMedium,
      ),
      node: booking.isSkipped
          ? SizedBox.square(
              dimension: 38,
              child: Icon(
                Icons.remove_circle_outline_rounded,
                size: 22,
                color: context.colors.inkSoft,
              ),
            )
          : TickCircle(
              done: booking.isDone,
              label: booking.title,
              onTap: () => _toggle(context),
            ),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(12, 6, 2, 6),
        borderColor: isNow ? context.colors.highlight : null,
        onTap: () => showBookingForm(context, booking: booking),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 32,
              decoration: BoxDecoration(
                color: tone,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DoneText(
                    booking.title,
                    done: booking.isDone || booking.isSkipped,
                  ),
                  Text(
                    [
                      Fmt.minutes(booking.duration),
                      if (booking.isSkipped) 'Skipped',
                      if (target != null) target.title,
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            if (isNow) Pill('Now', color: context.accent),
            if (booking.seriesId != null && !isNow)
              Icon(
                Icons.repeat_rounded,
                size: 15,
                color: context.colors.inkSoft,
                semanticLabel: 'Repeats',
              ),
            ActionMenu([
              if (!booking.isDone)
                menuAction(
                  Icons.arrow_forward_rounded,
                  'Move to tomorrow',
                  () => store.moveToTomorrow(booking, Clock.today()),
                ),
              if (!booking.isDone)
                menuAction(
                  booking.isSkipped
                      ? Icons.undo_rounded
                      : Icons.remove_circle_outline_rounded,
                  booking.isSkipped ? 'Bring back' : 'Skip',
                  () => store.setBookingStatus(
                    booking,
                    booking.isSkipped
                        ? BookingStatus.planned
                        : BookingStatus.skipped,
                  ),
                ),
              menuAction(
                Icons.edit_outlined,
                'Edit',
                () => showBookingForm(context, booking: booking),
              ),
              menuAction(
                Icons.delete_outline_rounded,
                'Delete',
                () => _delete(context),
                danger: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
