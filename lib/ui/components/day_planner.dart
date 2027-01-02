import '../flows/booking_flow.dart';
import '../ui.dart';
import 'booking_tile.dart';
import 'task_tile.dart';

/// The bookings of [day] on a timeline.
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final bookings = store.bookingsOn(day);
    final logs = store.studyLogs.all.where((l) => l.date.isSameDay(day));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            day.isSameDay(Clock.today())
                ? 'Today\'s plan'
                : 'Plan for ${Fmt.relativeDay(day)}',
            count: bookings.isEmpty
                ? null
                : '${bookings.where((b) => b.isDone).length}/${bookings.length}',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!day.isAfter(Clock.today()))
                  IconButton(
                    tooltip: 'Log study time',
                    onPressed: () => showStudyLogForm(context, day: day),
                    icon: const Icon(Icons.more_time_rounded, size: 20),
                  ),
                IconButton(
                  tooltip: 'Book learning',
                  onPressed: () => showBookingForm(context, day: day),
                  icon: const Icon(Icons.add_rounded, size: 22),
                ),
              ],
            ),
          ),
          if (bookings.isEmpty)
            EmptyState(
              icon: Icons.event_available_rounded,
              title: 'Nothing booked',
              message: 'Pick a topic and a time, then tick it off when done.',
              action: 'Book learning',
              onAction: () => showBookingForm(context, day: day),
            )
          else
            for (final (i, booking) in bookings.indexed)
              BookingTile(
                key: ValueKey(booking.id),
                booking: booking,
                isFirst: i == 0,
                isLast: i == bookings.length - 1,
                afterDone: i > 0 && bookings[i - 1].isDone,
              ),
          for (final log in logs)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: 4),
              leading: IconBadge(
                Icons.more_time_rounded,
                size: 30,
                color: context.colors.info,
              ),
              title: Text(log.title, style: context.text.titleSmall),
              subtitle: Text('${Fmt.minutes(log.minutes)} logged'),
              trailing: IconButton(
                tooltip: 'Remove log',
                onPressed: () => store.studyLogs.delete(log),
                icon: const Icon(Icons.close_rounded, size: 16),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tasks due on [day].
class DayTasks extends StatelessWidget {
  const DayTasks({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<LearningStore>().tasksOn(day);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: SectionTitle(
              'Tasks due',
              count: tasks.isEmpty
                  ? null
                  : '${tasks.where((t) => t.isDone).length}/${tasks.length}',
            ),
          ),
          QuickTaskField(due: day),
          for (final task in tasks)
            TaskTile(key: ValueKey(task.id), task: task, showDue: false),
        ],
      ),
    );
  }
}

/// The free checklist of [day].
class DayChecklistCard extends StatelessWidget {
  const DayChecklistCard({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final record = store.checklistOf(day);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: SectionTitle('Checklist'),
          ),
          ChecklistEditor(
            key: ValueKey(record.id),
            items: record.checklist,
            onChanged: () => store.dayChecklists.save(record),
          ),
        ],
      ),
    );
  }
}

/// A note for [day] that also appears in Notes.
class DayNoteCard extends StatelessWidget {
  const DayNoteCard({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Day note'),
          AutosaveField(
            key: ValueKey('note-${day.dayKey}'),
            initial: store.noteOf(day)?.body ?? '',
            hint: 'What did you learn? It saves as you type.',
            minLines: 2,
            maxLines: 8,
            plain: true,
            style: context.text.bodyMedium,
            onSave: (text) => store.saveDayNote(day, text),
          ),
        ],
      ),
    );
  }
}
