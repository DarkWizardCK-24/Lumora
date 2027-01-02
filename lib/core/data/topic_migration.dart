import 'dart:convert';

import '../models/entity.dart';

typedef RecordChanges = ({Map<String, String> put, List<String> delete});

/// Turns milestones and one-day targets of older versions into topics.
///
/// Ids stay the same, so attachments keep their owner. Running it again on
/// half-moved records is safe: a topic that exists is never overwritten.
RecordChanges moveToTopics(Map<String, String> raw) {
  final put = <String, String>{}, delete = <String>[];
  for (final MapEntry(:key, :value) in raw.entries) {
    final isMilestone = key.startsWith('milestone/');
    if (!isMilestone && !key.startsWith('daily/')) continue;
    final old = jsonDecode(value) as Json;
    if (!isMilestone && old['date'] == null) continue;
    final doneOn = (old['doneOn'] as List?)?.cast<String>() ?? const [];
    final topicKey = 'topic/${old['id']}';
    if (!raw.containsKey(topicKey)) {
      put[topicKey] = jsonEncode({
        'id': old['id'],
        'targetId': old['targetId'],
        'title': old['title'],
        'day': isMilestone ? old['due'] : old['date'],
        'doneAt': isMilestone
            ? old['doneAt']
            : doneOn.isEmpty
            ? null
            : '${doneOn.first}T12:00:00.000',
        'checklist': old['checklist'] ?? const [],
      });
    }
    delete.add(key);
  }
  return (put: put, delete: delete);
}
