import '../utils/dates.dart';
import '../utils/ids.dart';
import 'entity.dart';

enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;
}

enum SolveResult {
  solved('Solved'),
  withHelp('With help'),
  unsolved('Not solved');

  const SolveResult(this.label);
  final String label;
}

class CodingProblem implements Entity {
  CodingProblem({
    String? id,
    required this.title,
    this.platform = '',
    this.difficulty = Difficulty.easy,
    this.result = SolveResult.solved,
    this.minutes = 0,
    this.approach = '',
    this.code = '',
    this.language = 'Python',
    required this.date,
    this.reviewStage = 0,
    this.nextReview,
  }) : id = id ?? newId();

  factory CodingProblem.fromJson(Json j) => CodingProblem(
    id: j['id'],
    title: j['title'],
    platform: j['platform'] ?? '',
    difficulty: enumByName(Difficulty.values, j['difficulty'], Difficulty.easy),
    result: enumByName(SolveResult.values, j['result'], SolveResult.solved),
    minutes: j['minutes'] ?? 0,
    approach: j['approach'] ?? '',
    code: j['code'] ?? '',
    language: j['language'] ?? 'Python',
    date: parseDay(j['date']),
    reviewStage: j['reviewStage'] ?? 0,
    nextReview: j['nextReview'] == null ? null : parseDay(j['nextReview']),
  );

  @override
  final String id;
  String title;
  String platform;
  Difficulty difficulty;
  SolveResult result;
  int minutes;
  String approach;
  String code;
  String language;
  DateTime date;

  /// How many revisions in a row went well.
  int reviewStage;

  /// Null once the problem has left the revision queue.
  DateTime? nextReview;

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'platform': platform,
    'difficulty': difficulty.name,
    'result': result.name,
    'minutes': minutes,
    'approach': approach,
    'code': code,
    'language': language,
    'date': date.dayKey,
    'reviewStage': reviewStage,
    'nextReview': nextReview?.dayKey,
  };
}
