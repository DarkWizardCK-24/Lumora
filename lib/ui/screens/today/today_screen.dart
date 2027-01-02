import '../../../core/providers/session_provider.dart';
import '../../components/daily_goals.dart';
import '../../components/day_planner.dart';
import '../../components/getting_started.dart';
import '../../components/target_card.dart';
import '../../components/upcoming.dart';
import '../../flows/booking_flow.dart';
import '../../flows/target_flow.dart';
import '../../ui.dart';
import 'goal_hero.dart';
import 'week_strip.dart';

/// The daily planner: goal ring, week strip, timeline, tasks and checklist.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _day = Clock.today();

  String get _greeting => switch (Clock.now().hour) {
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final name = context.select<SessionProvider, String>(
      (s) => s.account?.name.split(' ').first ?? '',
    );
    return AppPage(
      title: '$_greeting, $name',
      subtitle: Fmt.longDay(Clock.today()),
      actions: [
        PrimaryAction(
          label: 'Book learning',
          onPressed: () => showBookingForm(context, day: _day),
        ),
      ],
      children: [
        const GoalHero(),
        const SizedBox(height: 12),
        if (GettingStarted.isNeeded(context.watch<LearningStore>())) ...[
          const GettingStarted(),
          const SizedBox(height: 12),
        ],
        WeekStrip(selected: _day, onSelected: (d) => setState(() => _day = d)),
        const SizedBox(height: 12),
        TwoColumns(
          main: AnimatedSwitcher(
            duration: Motion.normal(context),
            child: Stacked(
              key: ValueKey(_day),
              children: [
                DailyGoalsCard(day: _day),
                DayTimeline(day: _day),
                DayNoteCard(day: _day),
              ],
            ),
          ),
          side: Column(
            children: [
              DayTasks(day: _day),
              const SizedBox(height: 12),
              DayChecklistCard(day: _day),
              const SizedBox(height: 12),
              const UpcomingDeadlines(limit: 4),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _ActiveTargets(),
      ],
    );
  }
}

class _ActiveTargets extends StatelessWidget {
  const _ActiveTargets();

  @override
  Widget build(BuildContext context) {
    final targets = context.watch<LearningStore>().activeTargets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Active targets',
          count: targets.isEmpty ? null : '${targets.length}',
          trailing: TextButton(
            onPressed: () =>
                context.read<NavProvider>().goTo(AppSection.targets),
            child: const Text('See all'),
          ),
        ),
        const SizedBox(height: 6),
        if (targets.isEmpty)
          AppCard(
            child: EmptyState(
              icon: Icons.flag_rounded,
              title: 'Set your first target',
              message:
                  'Choose what to learn and by when. Lumora tells you '
                  'if you are on track.',
              action: 'Set a target',
              onAction: () => showTargetForm(context),
            ),
          )
        else
          TileGrid(
            minWidth: 320,
            children: [
              for (final t in targets.take(6))
                TargetCard(key: ValueKey(t.id), target: t),
            ],
          ),
      ],
    );
  }
}
