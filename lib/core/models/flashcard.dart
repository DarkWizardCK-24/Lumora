import '../utils/dates.dart';
import '../utils/ids.dart';
import 'entity.dart';

class Deck implements Entity {
  Deck({String? id, required this.name, this.colorIndex = 0})
    : id = id ?? newId();

  factory Deck.fromJson(Json j) =>
      Deck(id: j['id'], name: j['name'], colorIndex: j['colorIndex'] ?? 0);

  @override
  final String id;
  String name;
  int colorIndex;

  @override
  Json toJson() => {'id': id, 'name': name, 'colorIndex': colorIndex};
}

/// A card with its SM-2 scheduling state.
class Flashcard implements Entity {
  Flashcard({
    String? id,
    required this.deckId,
    required this.front,
    required this.back,
    required this.due,
    this.ease = 2.5,
    this.interval = 0,
    this.repetitions = 0,
  }) : id = id ?? newId();

  factory Flashcard.fromJson(Json j) => Flashcard(
    id: j['id'],
    deckId: j['deckId'],
    front: j['front'],
    back: j['back'],
    due: parseDay(j['due']),
    ease: (j['ease'] as num).toDouble(),
    interval: j['interval'] ?? 0,
    repetitions: j['repetitions'] ?? 0,
  );

  @override
  final String id;
  final String deckId;
  String front;
  String back;
  DateTime due;
  double ease;

  /// Days until the next review.
  int interval;
  int repetitions;

  @override
  Json toJson() => {
    'id': id,
    'deckId': deckId,
    'front': front,
    'back': back,
    'due': due.dayKey,
    'ease': ease,
    'interval': interval,
    'repetitions': repetitions,
  };
}
