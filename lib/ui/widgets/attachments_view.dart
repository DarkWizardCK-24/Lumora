import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/attachment.dart';
import '../../core/models/note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/attachment_service.dart';
import '../../core/services/notes_service.dart';
import '../utils/app_snack.dart';
import 'code_view.dart';
import 'confirmation_dialog.dart';
import 'form_dialog.dart';

const _languageByExt = {
  'py': 'Python', 'dart': 'Dart', 'js': 'JavaScript', 'ts': 'TypeScript', 'java': 'Java', 'c': 'C', 'h': 'C', 'cpp': 'C++',
  'cs': 'C#', 'go': 'Go', 'rs': 'Rust', 'sql': 'SQL', 'sh': 'Shell', 'kt': 'Kotlin', 'rb': 'Ruby', 'php': 'PHP',
  'html': 'HTML', 'css': 'CSS', 'json': 'JSON', 'yaml': 'YAML', 'yml': 'YAML', 'md': 'Markdown', 'txt': 'Text', 'csv': 'CSV',
};

String _fmtSize(int b) => b < 1024 ? '$b B' : b < 1024 * 1024 ? '${(b / 1024).toStringAsFixed(1)} KB' : '${(b / 1048576).toStringAsFixed(1)} MB';

IconData _iconFor(Attachment a) {
  if (a.isNote) return Icons.sticky_note_2_outlined;
  if (a.kind == 'code' || _languageByExt.containsKey(a.extension)) return Icons.code_rounded;
  return switch (a.extension) {
    'png' || 'jpg' || 'jpeg' || 'gif' => Icons.image_outlined,
    'pdf' => Icons.picture_as_pdf_outlined,
    _ => Icons.insert_drive_file_outlined,
  };
}

/// Files, code you wrote and notes attached to a milestone, target or day.
class AttachmentsView extends ConsumerWidget {
  const AttachmentsView({super.key, required this.parentType, required this.parentId});
  final String parentType, parentId;

  Future<void> _attachFiles(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFiles();
    final repo = ref.read(repoProvider);
    var added = 0;
    for (final f in picked) {
      final path = f.path;
      if (path == null) continue;
      final bytes = await File(path).readAsBytes();
      if (bytes.length > maxAttachmentBytes) {
        if (context.mounted) toast(context, '${f.name} is over 8 MB, so it was skipped.', error: true);
        continue;
      }
      final ext = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
      await repo.saveAttachment(Attachment(
          parentType: parentType, parentId: parentId, kind: 'file', name: f.name, language: _languageByExt[ext] ?? '', size: bytes.length, data: bytes));
      added++;
    }
    if (added > 0 && context.mounted) toast(context, added == 1 ? 'File attached' : '$added files attached');
  }

  Future<void> _writeCode(BuildContext context, WidgetRef ref) async {
    final v = await showForm(context,
        title: 'Save a program',
        submitLabel: 'Attach',
        fields: const [
          FText('name', 'File name', required: true, hint: 'e.g. two_sum.py'),
          FText('code', 'Paste or type your code', multiline: true, required: true),
        ]);
    if (v == null) return;
    var name = (v['name'] as String).trim();
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    if (ext.isEmpty) name = '$name.py';
    final bytes = _utf8(v['code'] as String);
    await ref.read(repoProvider).saveAttachment(Attachment(
        parentType: parentType,
        parentId: parentId,
        kind: 'code',
        name: name,
        language: _languageByExt[name.split('.').last.toLowerCase()] ?? '',
        size: bytes.length,
        data: bytes));
  }

  Future<void> _attachNote(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(repoProvider);
    final notes = await repo.notes();
    if (!context.mounted) return;
    final v = await showForm(context,
        title: 'Attach a note',
        submitLabel: 'Attach',
        fields: [
          if (notes.isNotEmpty)
            FChoice('noteId', 'Pick one of your notes', {for (final n in notes) n.id: n.title.isEmpty ? 'Untitled' : n.title}, allowNone: true),
          const FText('title', 'Or write a new note: title'),
          const FText('body', 'Note text', multiline: true),
        ]);
    if (v == null) return;
    var noteId = v['noteId'] as String?;
    var name = notes.where((n) => n.id == noteId).firstOrNull?.title ?? '';
    final body = ((v['body'] as String?) ?? '').trim();
    if (noteId == null && body.isNotEmpty) {
      final title = ((v['title'] as String?) ?? '').trim();
      final n = Note(title: title.isEmpty ? 'Note' : title, body: body);
      await repo.saveNote(n);
      noteId = n.id;
      name = n.title;
    }
    if (noteId == null) return;
    await repo.saveAttachment(Attachment(parentType: parentType, parentId: parentId, kind: 'note', name: name.isEmpty ? 'Untitled' : name, noteId: noteId));
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Attachment a) async {
    final repo = ref.read(repoProvider);
    final full = a.isNote ? a : await repo.attachment(a.id);
    if (full == null || !context.mounted) return;
    String? body;
    if (a.isNote) {
      final n = (await repo.notes()).where((n) => n.id == a.noteId).firstOrNull;
      body = n?.body ?? 'This note was deleted.';
    } else {
      body = full.text;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Icon(_iconFor(a), color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(a.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                if (!a.isNote)
                  TextButton.icon(
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Save a copy'),
                    onPressed: () async {
                      final d = full.data;
                      if (d == null) return;
                      final saved = await FilePicker.saveFile(fileName: a.name, bytes: d);
                      if (saved != null && c.mounted) toast(c, 'Saved');
                    },
                  ),
                IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded)),
              ]),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: body == null
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('This file can\'t be previewed. Use "Save a copy" to open it in another app.', style: TextStyle(color: Palette.muted)))
                      : a.isNote
                          ? SelectableText(body, style: const TextStyle(height: 1.5))
                          : CodeView(body, language: a.language),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(attachmentsProvider((parentType, parentId))).value ?? const <Attachment>[];
    final repo = ref.read(repoProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (list.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Attach the programs you wrote, files, logs or notes.', style: TextStyle(color: Palette.muted)),
        ),
      for (final a in list)
        Card(
          margin: const EdgeInsets.only(bottom: 6),
          child: ListTile(
            dense: true,
            leading: Icon(_iconFor(a), color: Theme.of(context).colorScheme.primary),
            title: Text(a.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(a.isNote ? 'Note' : [if (a.language.isNotEmpty) a.language, _fmtSize(a.size)].join(' · ')),
            onTap: () => _open(context, ref, a),
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () async {
                if (await confirm(context, 'Remove attachment?', '"${a.name}" will be removed from here.', action: 'Remove')) {
                  await repo.deleteAttachment(a.id);
                }
              },
            ),
          ),
        ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: () => _attachFiles(context, ref), icon: const Icon(Icons.attach_file_rounded, size: 18), label: const Text('Attach file')),
        OutlinedButton.icon(onPressed: () => _writeCode(context, ref), icon: const Icon(Icons.code_rounded, size: 18), label: const Text('Add program')),
        OutlinedButton.icon(onPressed: () => _attachNote(context, ref), icon: const Icon(Icons.sticky_note_2_outlined, size: 18), label: const Text('Add note')),
      ]),
    ]);
  }
}

Uint8List _utf8(String s) => Uint8List.fromList(const Utf8Encoder().convert(s));
