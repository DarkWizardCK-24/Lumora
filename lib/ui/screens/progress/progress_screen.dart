import '../../components/target_time.dart';
import '../../ui.dart';
import 'activity_map.dart';
import 'week_chart.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  DateTime _monday = Clock.today().startOfWeek;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final total = store.totalMinutes;
    return AppPage(
      title: 'Progress',
      subtitle: 'How your learning adds up',
      children: [
        TileGrid(
          minWidth: 150,
          gap: 10,
          children: [
            _Stat(
              Icons.schedule_rounded,
              'This week',
              store.minutesInWeek(Clock.today()),
              Fmt.minutes,
            ),
            _Stat(
              Icons.local_fire_department_rounded,
              'Current streak',
              store.currentStreak,
              _days,
            ),
            _Stat(
              Icons.emoji_events_rounded,
              'Longest streak',
              store.longestStreak,
              _days,
            ),
            _Stat(Icons.functions_rounded, 'All time', total, Fmt.minutes),
          ],
        ),
        const SizedBox(height: 12),
        TwoColumns(
          main: WeekChart(
            monday: _monday,
            onMove: (weeks) =>
                setState(() => _monday = _monday.plusDays(7 * weeks)),
          ),
          side: _WeeklyReviewCard(
            key: ValueKey(_monday.dayKey),
            monday: _monday,
          ),
        ),
        const SizedBox(height: 12),
        const TwoColumns(main: ActivityMap(), side: TargetTime()),
      ],
    );
  }

  static String _days(int n) => '$n day${n == 1 ? '' : 's'}';
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.label, this.value, this.format);

  final IconData icon;
  final String label;
  final int value;
  final String Function(int) format;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        IconBadge(icon, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                child: CountUp(
                  value,
                  format: format,
                  style: context.text.titleMedium,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _WeeklyReviewCard extends StatelessWidget {
  const _WeeklyReviewCard({super.key, required this.monday});

  final DateTime monday;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    WeeklyReview review() =>
        store.reviews[monday.dayKey] ?? WeeklyReview(id: monday.dayKey);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Weekly review'),
          const SizedBox(height: 4),
          Labelled(
            'What went well?',
            child: AutosaveField(
              initial: review().wins,
              hint: 'One thing you are proud of',
              minLines: 2,
              maxLines: 5,
              onSave: (t) => store.reviews.save(review()..wins = t),
            ),
          ),
          Labelled(
            'What will you change next week?',
            child: AutosaveField(
              initial: review().improve,
              hint: 'One small change',
              minLines: 2,
              maxLines: 5,
              onSave: (t) => store.reviews.save(review()..improve = t),
            ),
          ),
        ],
      ),
    );
  }
}
