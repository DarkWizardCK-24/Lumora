import '../../ui.dart';

/// The cards to review today, grouped by deck. Answers stay hidden.
class DueCards extends StatelessWidget {
  const DueCards({super.key});

  static const _perDeck = 4;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final decks = [
      for (final deck in store.decks.all)
        if (store.dueCards(deck) case final cards when cards.isNotEmpty)
          (deck: deck, cards: cards),
    ];
    return TitledCard(
      title: 'To review today',
      children: [
        if (decks.isEmpty)
          const EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'All caught up',
            message: 'The chart shows when the next cards come back.',
          ),
        for (final (:deck, :cards) in decks) ...[
          Row(
            children: [
              Expanded(child: Text(deck.name, style: context.text.titleSmall)),
              TextButton(
                onPressed: () => context.read<NavProvider>().open(
                  AppSection.flashcards,
                  deck.id,
                ),
                child: const Text('Open deck'),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final card in cards.take(_perDeck))
                Pill(card.front, color: labelColor(deck.colorIndex)),
              if (cards.length > _perDeck)
                Pill('+${cards.length - _perDeck} more'),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
