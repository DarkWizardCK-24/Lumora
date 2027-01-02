import 'dart:math';

import '../../ui.dart';

/// Shows the due cards one by one. Tap to flip, then rate.
class DeckReview extends StatefulWidget {
  const DeckReview({super.key, required this.deck, required this.onClose});

  final Deck deck;
  final VoidCallback onClose;

  @override
  State<DeckReview> createState() => _DeckReviewState();
}

class _DeckReviewState extends State<DeckReview> {
  late final List<Flashcard> _queue = context.read<LearningStore>().dueCards(
    widget.deck,
  );
  late final int _total = _queue.length;
  int _finished = 0;
  int _step = 0;
  bool _flipped = false;

  Future<void> _rate(Recall recall) async {
    final card = _queue.removeAt(0);
    setState(() {
      _flipped = false;
      _step++;
      // A forgotten card comes round again before the session ends.
      if (recall == Recall.again) {
        _queue.add(card);
      } else {
        _finished++;
      }
    });
    await context.read<LearningStore>().reviewCard(card, recall);
    if (mounted && _queue.isEmpty) celebrate(context);
  }

  String _nextIn(Flashcard card, Recall recall) {
    if (recall == Recall.again) return 'soon';
    final days = sm2(card, recall).interval;
    return days < 30 ? '${days}d' : '${(days / 30).round()}mo';
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Stop reviewing',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: 8),
                Expanded(child: ProgressLine(value: _finished / _total)),
                const SizedBox(width: 12),
                Text('$_finished/$_total', style: context.text.labelMedium),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.normal(context),
                child: _queue.isEmpty
                    ? _finish(context)
                    : _cardView(context, _queue.first),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _finish(BuildContext context) => Center(
    child: EmptyState(
      icon: Icons.emoji_events_rounded,
      title: 'Review finished',
      message: 'You went through $_total card${_total == 1 ? '' : 's'}.',
      action: 'Back to the deck',
      onAction: widget.onClose,
    ),
  );

  Widget _cardView(BuildContext context, Flashcard card) => Column(
    key: ValueKey('${card.id}-$_step'),
    children: [
      Expanded(
        child: Semantics(
          button: true,
          label: _flipped ? null : 'Show the answer',
          child: GestureDetector(
            onTap: () => setState(() => _flipped = !_flipped),
            child: _FlipCard(
              flipped: _flipped,
              front: _side(context, 'Question', card.front, false),
              back: _side(context, 'Answer', card.back, true),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 54,
        child: _flipped
            ? Row(
                children: [
                  for (final recall in Recall.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: switch (recall) {
                              Recall.again => context.colors.danger,
                              Recall.hard => context.colors.warning,
                              Recall.good => context.accent,
                              Recall.easy => context.colors.success,
                            },
                          ),
                          onPressed: () => _rate(recall),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(recall.label),
                              Text(
                                _nextIn(card, recall),
                                style: context.text.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => setState(() => _flipped = true),
                  child: const Text('Show answer'),
                ),
              ),
      ),
    ],
  );

  Widget _side(BuildContext context, String label, String text, bool isBack) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isBack ? context.colors.deep : context.colors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: context.colors.line),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: context.text.labelMedium!.copyWith(
                color: isBack ? context.colors.glow : context.accent,
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: context.text.titleLarge!.copyWith(
                      color: isBack ? Colors.white : null,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Turns around its vertical axis between [front] and [back].
class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.flipped,
    required this.front,
    required this.back,
  });

  final bool flipped;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: flipped ? 1.0 : 0.0),
    duration: Motion.normal(context),
    curve: Curves.easeInOut,
    builder: (context, t, _) {
      final showBack = t > 0.5;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(pi * (showBack ? t - 1 : t)),
        child: showBack ? back : front,
      );
    },
  );
}
