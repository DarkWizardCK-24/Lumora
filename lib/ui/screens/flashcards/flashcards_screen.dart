import '../../flows/flashcard_flow.dart';
import '../../ui.dart';
import 'deck_detail.dart';
import 'due_cards.dart';
import 'review_forecast.dart';

/// All decks, or the open one.
class FlashcardsScreen extends StatelessWidget {
  const FlashcardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final open = store.decks[context.watch<NavProvider>().detailId];
    if (open != null) return DeckDetail(key: ValueKey(open.id), deck: open);
    final decks = store.decks.all.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final due = decks.fold(0, (sum, d) => sum + store.dueCards(d).length);
    return AppPage(
      title: 'Flashcards',
      subtitle: due == 0 ? 'Nothing to review today' : '$due to review today',
      actions: [
        PrimaryAction(
          label: 'New deck',
          onPressed: () => showDeckForm(context),
        ),
      ],
      children: [
        if (decks.isEmpty)
          Intro(
            icon: Icons.style_rounded,
            title: 'No decks yet',
            message:
                'Lumora shows each card again just before you would '
                'forget it.',
            action: 'Create a deck',
            onAction: () => showDeckForm(context),
            steps: const [
              (
                icon: Icons.edit_note_rounded,
                title: 'Write cards',
                text: 'A question on the front, the answer on the back.',
              ),
              (
                icon: Icons.touch_app_rounded,
                title: 'Say how it went',
                text: 'Flip the card and rate how well you knew it.',
              ),
              (
                icon: Icons.update_rounded,
                title: 'See it again in time',
                text: 'Easy cards wait longer, hard ones come back soon.',
              ),
            ],
          )
        else
          TwoColumns(
            main: Stacked(
              children: [
                TileGrid(
                  minWidth: 280,
                  children: [for (final d in decks) _DeckCard(d)],
                ),
                const DueCards(),
              ],
            ),
            side: const ReviewForecast(),
          ),
      ],
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard(this.deck);

  final Deck deck;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final total = store.cardsIn(deck).length;
    final due = store.dueCards(deck).length;
    final tone = labelColor(deck.colorIndex);
    return AppCard(
      onTap: () =>
          context.read<NavProvider>().open(AppSection.flashcards, deck.id),
      child: Row(
        children: [
          IconBadge(Icons.style_rounded, color: tone, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deck.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                Text(
                  '$total card${total == 1 ? '' : 's'}',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          Pill(
            due == 0 ? 'Up to date' : '$due due',
            color: due == 0 ? context.colors.success : context.colors.warning,
          ),
        ],
      ),
    );
  }
}
