import '../models/attachment.dart';
import 'repository.dart';

/// Biggest file that can be attached. Files live inside the encrypted database.
const maxAttachmentBytes = 8 * 1024 * 1024;

extension AttachmentService on Repository {
  Future<List<ChecklistItem>> checklist(String type, String id) async => mapRows(
      await db.query('checklist_items', where: 'parent_type = ? AND parent_id = ?', args: [type, id], orderBy: 'position, created_at'),
      ChecklistItem.fromMap);

  /// parent id -> (done, total) for every checklist of this parent type.
  Future<Map<String, (int, int)>> checklistCounts(String type) async {
    final rows = await db.raw(
        'SELECT parent_id, SUM(done) AS d, COUNT(*) AS n FROM checklist_items WHERE parent_type = ? GROUP BY parent_id', [type]);
    return {for (final r in rows) r['parent_id'] as String: ((r['d'] as int?) ?? 0, r['n'] as int)};
  }

  Future<void> saveChecklistItem(ChecklistItem i) => db.upsert('checklist_items', i.toMap());
  Future<void> deleteChecklistItem(String id) => db.delete('checklist_items', id);

  /// Attachment rows without their file contents, so lists stay fast.
  Future<List<Attachment>> attachments(String type, String id) async => mapRows(
      await db.raw(
          'SELECT id, parent_type, parent_id, kind, name, language, size, note_id, created_at, updated_at, NULL AS data '
          'FROM attachments WHERE parent_type = ? AND parent_id = ? ORDER BY created_at DESC',
          [type, id]),
      Attachment.fromMap);

  Future<Map<String, int>> attachmentCounts(String type) async {
    final rows = await db.raw('SELECT parent_id, COUNT(*) AS n FROM attachments WHERE parent_type = ? GROUP BY parent_id', [type]);
    return {for (final r in rows) r['parent_id'] as String: r['n'] as int};
  }

  Future<Attachment?> attachment(String id) async {
    final r = await db.byId('attachments', id);
    return r == null ? null : Attachment.fromMap(r);
  }

  Future<void> saveAttachment(Attachment a) => db.upsert('attachments', a.toMap());
  Future<void> deleteAttachment(String id) => db.delete('attachments', id);

  /// Removes everything attached to a parent that is being deleted.
  Future<void> deleteChildrenOf(String type, String id) async {
    await db.db.delete('checklist_items', where: 'parent_type = ? AND parent_id = ?', whereArgs: [type, id]);
    await db.db.delete('attachments', where: 'parent_type = ? AND parent_id = ?', whereArgs: [type, id]);
    db.notifyChanged();
  }
}
