import 'dart:math';

import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';

/// How well a card was remembered, with its SM-2 quality score.
enum Recall {
  again('Again', 1),
  hard('Hard', 3),
  good('Good', 4),
  easy('Easy', 5);

  const Recall(this.label, this.quality);
  final String label;
  final int quality;
}

typedef Schedule = ({double ease, int interval, int repetitions});

/// The SM-2 spaced-repetition step.
Schedule sm2(Flashcard card, Recall recall) {
  final q = recall.quality;
  final ease = max(1.3, card.ease + 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
  if (q < 3) return (ease: ease, interval: 1, repetitions: 0);
  final interval = switch (card.repetitions) {
    0 => 1,
    1 => 6,
    _ => (card.interval * ease).round(),
  };
  return (ease: ease, interval: interval, repetitions: card.repetitions + 1);
}

/// Days between revisions of a coding problem.
const problemIntervals = [1, 3, 7, 14, 30];

extension ReviewService on LearningStore {
  List<Flashcard> cardsIn(Deck deck) =>
      cards.all.where((c) => c.deckId == deck.id).toList();

  List<Flashcard> dueCards(Deck deck) =>
      cardsIn(deck).where((c) => !c.due.isAfter(Clock.today())).toList()
        ..sort((a, b) => a.due.compareTo(b.due));

  Future<void> reviewCard(Flashcard card, Recall recall) {
    final next = sm2(card, recall);
    return cards.save(
      card
        ..ease = next.ease
        ..interval = next.interval
        ..repetitions = next.repetitions
        ..due = Clock.today().plusDays(next.interval),
    );
  }

  Future<void> deleteDeck(Deck deck) async {
    await cards.deleteAll(cardsIn(deck));
    await decks.delete(deck);
  }

  List<CodingProblem> get dueProblems =>
      problems.all
          .where(
            (p) =>
                p.nextReview != null && !p.nextReview!.isAfter(Clock.today()),
          )
          .toList()
        ..sort((a, b) => a.nextReview!.compareTo(b.nextReview!));

  /// Solved again moves a step further out; struggling starts over.
  Future<void> reviseProblem(CodingProblem problem, {required bool solved}) {
    final stage = solved ? problem.reviewStage + 1 : 0;
    return problems.save(
      problem
        ..reviewStage = stage
        ..nextReview = stage < problemIntervals.length
            ? Clock.today().plusDays(problemIntervals[stage])
            : null,
    );
  }
}
