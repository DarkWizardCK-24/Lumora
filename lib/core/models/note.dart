import '../utils/clock.dart';
import '../utils/ids.dart';
import 'entity.dart';

class Note implements Entity {
  Note({
    String? id,
    this.title = '',
    this.body = '',
    List<String>? tags,
    this.favourite = false,
    this.archived = false,
    this.dayKey,
    this.topicId,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
       tags = tags ?? [],
       updatedAt = updatedAt ?? Clock.now();

  factory Note.fromJson(Json j) => Note(
    id: j['id'],
    title: j['title'] ?? '',
    body: j['body'] ?? '',
    tags: [...(j['tags'] as List? ?? const []).cast<String>()],
    favourite: j['favourite'] ?? false,
    archived: j['archived'] ?? false,
    dayKey: j['dayKey'],
    topicId: j['topicId'],
    updatedAt: dateOrNull(j['updatedAt']),
  );

  @override
  final String id;
  String title;
  String body;
  final List<String> tags;
  bool favourite;
  bool archived;

  /// Set when this is the note of a calendar day.
  final String? dayKey;

  /// Set when this is the note of a topic.
  final String? topicId;
  DateTime updatedAt;

  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  /// True when every word of [query] appears in the title, body or tags.
  bool matches(String query) {
    final text = '$title\n$body\n${tags.join(' ')}'.toLowerCase();
    return query.toLowerCase().split(RegExp(r'\s+')).every(text.contains);
  }

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'tags': tags,
    'favourite': favourite,
    'archived': archived,
    'dayKey': dayKey,
    'topicId': topicId,
    'updatedAt': updatedAt.toIso8601String(),
  };
}
