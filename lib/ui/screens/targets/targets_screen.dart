import '../../components/day_topics.dart';
import '../../components/target_card.dart';
import '../../components/target_time.dart';
import '../../components/upcoming.dart';
import '../../flows/target_flow.dart';
import '../../ui.dart';
import 'target_detail.dart';
import 'topic_detail.dart';

/// All learning targets, or the open target or topic.
class TargetsScreen extends StatelessWidget {
  const TargetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final openId = context.watch<NavProvider>().detailId;
    if (store.targets[openId] case final target?) {
      return TargetDetail(key: ValueKey(openId), target: target);
    }
    if (store.topics[openId] case final topic?) {
      if (store.targets[topic.targetId] case final target?) {
        return TopicDetail(key: ValueKey(openId), topic: topic, target: target);
      }
    }
    final active = store.activeTargets, finished = store.finishedTargets;
    return AppPage(
      title: 'Targets',
      subtitle: 'What you want to learn, and by when',
      actions: [
        PrimaryAction(
          label: 'Set a target',
          onPressed: () => showTargetForm(context),
        ),
      ],
      children: [
        if (active.isEmpty && finished.isEmpty)
          Intro(
            icon: Icons.flag_rounded,
            title: 'No targets yet',
            message:
                'Pick something big to learn and a finish date. Split it into '
                'topics and cover one or two a day.',
            action: 'Set a target',
            onAction: () => showTargetForm(context),
            steps: const [
              (
                icon: Icons.flag_rounded,
                title: 'Set a target and a date',
                text: 'Say what you want to learn and when to finish.',
              ),
              (
                icon: Icons.topic_rounded,
                title: 'List the topics',
                text: 'Lumora puts one or two on each day until then.',
              ),
              (
                icon: Icons.edit_note_rounded,
                title: 'Learn and keep everything',
                text: 'Notes, code, files and a checklist for every topic.',
              ),
            ],
          ),
        if (active.isNotEmpty || finished.isNotEmpty) ...[
          _hero(store, active, finished),
          const SizedBox(height: 12),
          TwoColumns(
            mainFlex: 5,
            sideFlex: 3,
            main: Stacked(
              children: [
                if (active.isNotEmpty) _grid(active, detailed: true),
                const TargetTime(),
                if (finished.isNotEmpty) ...[
                  SectionTitle('Finished', count: '${finished.length}'),
                  _grid(finished),
                ],
              ],
            ),
            side: Stacked(
              children: [
                DayTopicsCard(day: Clock.today()),
                const UpcomingDeadlines(),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _hero(
    LearningStore store,
    List<Target> active,
    List<Target> finished,
  ) {
    final average = active.isEmpty
        ? 1.0
        : active.fold(0.0, (sum, t) => sum + store.progressOf(t)) /
              active.length;
    final onTrack = active
        .where((t) => store.forecastOf(t).health == TargetHealth.onTrack)
        .length;
    return HeroPanel(
      progress: average,
      ringValue: CountUp((average * 100).round(), format: (v) => '$v%'),
      ringCaption: 'on average',
      title: active.isEmpty
          ? 'All targets finished'
          : '$onTrack of ${active.length} on track',
      message: active.isEmpty
          ? 'Time to pick the next thing to learn.'
          : 'Next deadline: ${active.first.title}, '
                '${Fmt.relativeDay(active.first.due)}',
      stats: [
        (
          icon: Icons.flag_rounded,
          label: 'Active',
          value: active.length,
          format: (v) => '$v',
          onTap: null,
        ),
        (
          icon: Icons.emoji_events_rounded,
          label: 'Finished',
          value: finished.length,
          format: (v) => '$v',
          onTap: null,
        ),
        (
          icon: Icons.schedule_rounded,
          label: 'Studied',
          value: [
            ...active,
            ...finished,
          ].fold(0, (sum, t) => sum + store.minutesFor(t)),
          format: Fmt.minutes,
          onTap: null,
        ),
      ],
    );
  }

  Widget _grid(List<Target> targets, {bool detailed = false}) => TileGrid(
    minWidth: 300,
    children: [
      for (final t in targets)
        TargetCard(key: ValueKey(t.id), target: t, detailed: detailed),
    ],
  );
}
