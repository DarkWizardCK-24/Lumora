import '../../components/action_menu.dart';
import '../../flows/flashcard_flow.dart';
import '../../ui.dart';
import 'deck_review.dart';

class DeckDetail extends StatefulWidget {
  const DeckDetail({super.key, required this.deck});

  final Deck deck;

  @override
  State<DeckDetail> createState() => _DeckDetailState();
}

class _DeckDetailState extends State<DeckDetail> {
  bool _reviewing = false;

  Future<void> _delete() async {
    final store = context.read<LearningStore>();
    final nav = context.read<NavProvider>();
    final sure = await confirm(
      context,
      title: 'Delete ${widget.deck.name}?',
      message: 'All of its cards and their review history go too.',
      action: 'Delete deck',
    );
    if (!sure) return;
    nav.back();
    await store.deleteDeck(widget.deck);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final deck = widget.deck;
    if (_reviewing) {
      return DeckReview(
        deck: deck,
        onClose: () => setState(() => _reviewing = false),
      );
    }
    final cards = store.cardsIn(deck);
    final due = store.dueCards(deck).length;
    return AppPage(
      title: deck.name,
      subtitle: '${cards.length} card${cards.length == 1 ? '' : 's'}',
      maxWidth: 860,
      actions: [
        PrimaryAction(
          label: 'Add cards',
          onPressed: () => showCardForm(context, deck),
        ),
        ActionMenu([
          menuAction(
            Icons.edit_outlined,
            'Edit deck',
            () => showDeckForm(context, deck: deck),
          ),
          menuAction(
            Icons.delete_outline_rounded,
            'Delete deck',
            _delete,
            danger: true,
          ),
        ]),
      ],
      children: [
        if (cards.isEmpty)
          AppCard(
            child: EmptyState(
              icon: Icons.style_rounded,
              title: 'This deck is empty',
              message:
                  'Write a question on the front and the answer on '
                  'the back.',
              action: 'Add cards',
              onAction: () => showCardForm(context, deck),
            ),
          )
        else ...[
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    due == 0
                        ? 'You are up to date.'
                        : '$due card${due == 1 ? '' : 's'} ready to review',
                    style: context.text.titleSmall,
                  ),
                ),
                FilledButton.icon(
                  onPressed: due == 0
                      ? null
                      : () => setState(() => _reviewing = true),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Review'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 2, 6),
                onTap: () => showCardForm(context, deck, card: card),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(card.front, style: context.text.titleSmall),
                          Text(
                            card.back,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(
                      card.due.isAfter(Clock.today())
                          ? Fmt.relativeDay(card.due)
                          : 'Due',
                    ),
                    ActionMenu([
                      menuAction(Icons.delete_outline_rounded, 'Delete', () {
                        store.cards.delete(card);
                        context.showMessage(
                          'Card deleted.',
                          action: 'Undo',
                          onAction: () => store.cards.save(card),
                        );
                      }, danger: true),
                    ]),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
