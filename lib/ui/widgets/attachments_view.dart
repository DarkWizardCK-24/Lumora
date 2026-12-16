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

  Future<void> _edit(BuildContext context, WidgetRef ref, Attachment a) async {
    final repo = ref.read(repoProvider);
    if (a.isNote) {
      final n = (await repo.notes()).where((n) => n.id == a.noteId).firstOrNull;
      if (n == null) {
        if (context.mounted) toast(context, 'This note was deleted.', error: true);
        return;
      }
      if (!context.mounted) return;
      final v = await showForm(context,
          title: 'Edit note',
          fields: const [FText('title', 'Title', required: true), FText('body', 'Note text', multiline: true)],
          initial: {'title': n.title, 'body': n.body});
      if (v == null) return;
      n
        ..title = (v['title'] as String).trim()
        ..body = (v['body'] as String?) ?? '';
      await repo.saveNote(n);
      a.name = n.title;
      await repo.saveAttachment(a);
      return;
    }
    final full = a.kind == 'code' ? await repo.attachment(a.id) : a;
    if (full == null || !context.mounted) return;
    final isCode = a.kind == 'code';
    final v = await showForm(context,
        title: isCode ? 'Edit program' : 'Rename file',
        fields: [
          const FText('name', 'File name', required: true),
          if (isCode) const FText('code', 'Code', multiline: true, required: true),
        ],
        initial: {'name': a.name, if (isCode) 'code': full.text ?? ''});
    if (v == null) return;
    final name = (v['name'] as String).trim();
    full.name = name;
    full.language = _languageByExt[name.contains('.') ? name.split('.').last.toLowerCase() : ''] ?? full.language;
    if (isCode) {
      final bytes = _utf8(v['code'] as String);
      full.data = bytes;
      full.size = bytes.length;
    }
    await repo.saveAttachment(full);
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
    final groups = <(String, IconData, List<Attachment>)>[
      ('Files', Icons.attach_file_rounded, [for (final a in list) if (!a.isNote && a.kind != 'code') a]),
      ('Code', Icons.code_rounded, [for (final a in list) if (!a.isNote && a.kind == 'code') a]),
      ('Notes', Icons.sticky_note_2_outlined, [for (final a in list) if (a.isNote) a]),
    ];
    Future<void> remove(Attachment a) async {
      if (await confirm(context, 'Remove attachment?', '"${a.name}" will be removed from here.', action: 'Remove')) {
        await repo.deleteAttachment(a.id);
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (list.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('Attach the programs you wrote, files, logs or notes.', style: TextStyle(color: Palette.muted)),
        ),
      for (final g in groups)
        if (g.$3.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6, top: 2),
            child: Row(children: [
              Icon(g.$2, size: 15, color: Palette.muted),
              const SizedBox(width: 6),
              Text('${g.$1} · ${g.$3.length}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Palette.muted, letterSpacing: .3)),
            ]),
          ),
          LayoutBuilder(builder: (context, c) {
            const gap = 8.0;
            final cols = (c.maxWidth / 150).floor().clamp(1, 4);
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (final a in g.$3)
                SizedBox(width: w, child: _AttachmentTile(a, onOpen: () => _open(context, ref, a), onEdit: () => _edit(context, ref, a), onRemove: () => remove(a))),
            ]);
          }),
          const SizedBox(height: 12),
        ],
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: () => _attachFiles(context, ref), icon: const Icon(Icons.attach_file_rounded, size: 18), label: const Text('Attach file')),
        OutlinedButton.icon(onPressed: () => _writeCode(context, ref), icon: const Icon(Icons.code_rounded, size: 18), label: const Text('Add program')),
        OutlinedButton.icon(onPressed: () => _attachNote(context, ref), icon: const Icon(Icons.sticky_note_2_outlined, size: 18), label: const Text('Add note')),
      ]),
    ]);
  }
}

/// Compact grid card for one file, program or note.
class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile(this.a, {required this.onOpen, required this.onEdit, required this.onRemove});
  final Attachment a;
  final VoidCallback onOpen, onEdit, onRemove;

  @override
  Widget build(BuildContext context) {
    final color = a.isNote ? Palette.warning : a.kind == 'code' || _languageByExt.containsKey(a.extension) ? Palette.brand : Palette.brandBlue;
    return Card(
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm), side: BorderSide(color: color.withValues(alpha: 0.18))),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(_iconFor(a), size: 19, color: color),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 2),
                Text(a.isNote ? 'Note' : [if (a.language.isNotEmpty) a.language, _fmtSize(a.size)].join(' · '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 11)),
              ]),
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              padding: EdgeInsets.zero,
              iconSize: 18,
              icon: const Icon(Icons.more_vert_rounded, size: 18, color: Palette.muted),
              onSelected: (v) => v == 'edit' ? onEdit() : onRemove(),
              itemBuilder: (c) => [
                PopupMenuItem(value: 'edit', child: Text(a.isNote ? 'Edit note' : a.kind == 'code' ? 'Edit program' : 'Rename')),
                const PopupMenuItem(value: 'remove', child: Text('Remove')),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}

Uint8List _utf8(String s) => Uint8List.fromList(const Utf8Encoder().convert(s));
