import '../../../core/providers/session_provider.dart';
import '../../shell/destinations.dart';
import '../../ui.dart';

/// On phones: the sections that do not fit in the bottom bar.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final nav = context.read<NavProvider>();
    final account = context.read<SessionProvider>().account;
    final today = Clock.today();
    final cards = store.cards.all.where((c) => !c.due.isAfter(today)).length;
    final problems = store.dueProblems.length;
    final notes = store.notes.all.where((n) => !n.archived).length;
    final hints = {
      AppSection.notes: '$notes note${notes == 1 ? '' : 's'}',
      AppSection.flashcards: cards == 0 ? 'Up to date' : '$cards to review',
      AppSection.coding: problems == 0 ? 'Up to date' : '$problems to revise',
      AppSection.progress:
          '${Fmt.minutes(store.minutesInWeek(today))} this week',
    };
    final week = [for (var i = 0; i < 7; i++) today.startOfWeek.plusDays(i)];
    return AppPage(
      title: 'More',
      children: [
        AppCard(
          onTap: () => nav.open(AppSection.settings),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: context.colors.fill,
                child: Text(
                  (account?.name ?? '?').characters.first.toUpperCase(),
                  style: context.text.titleMedium!.copyWith(
                    color: context.colors.onFill,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account?.name ?? '', style: context.text.titleSmall),
                    Text(
                      'Goal, reminders, mail and account',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.settings_rounded, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TileGrid(
          minWidth: 140,
          children: [
            for (final MapEntry(key: section, value: hint) in hints.entries)
              AppCard(
                onTap: () => nav.open(section),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(destinationOf(section).icon),
                    const SizedBox(height: 10),
                    Text(
                      destinationOf(section).label,
                      style: context.text.titleSmall,
                    ),
                    Text(hint, maxLines: 1, style: context.text.bodySmall),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TitledCard(
          title: 'This week',
          count: '${store.currentStreak} day streak',
          children: [
            MiniBars(
              values: week.map(store.minutesOn).toList(),
              labels: week.map(Fmt.weekday).toList(),
              format: Fmt.minutes,
            ),
          ],
        ),
      ],
    );
  }
}
