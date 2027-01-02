import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/utils/code_highlighter.dart';
import '../ui.dart';

/// Lets the learner pick a file and attaches it to [ownerId].
Future<void> attachFile(BuildContext context, String ownerId) async {
  final store = context.read<LearningStore>();
  try {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    final size = file.lengthSync() ?? await file.length();
    final tooBig = size != null && size > Attachment.maxBytes;
    final bytes = tooBig ? null : await file.readAsBytes();
    if (bytes == null || bytes.length > Attachment.maxBytes) {
      if (context.mounted) {
        context.showMessage(
          '${file.name} is larger than ${Fmt.bytes(Attachment.maxBytes)}.',
        );
      }
      return;
    }
    await store.saveFile(
      Attachment(
        ownerId: ownerId,
        kind: AttachmentKind.file,
        name: file.name,
        size: bytes.length,
      ),
      bytes,
    );
  } catch (error) {
    debugPrint('Attaching a file failed: $error');
    if (context.mounted) {
      context.showMessage('That file could not be attached.');
    }
  }
}

/// Writes a copy of a file or program wherever the learner chooses.
Future<void> exportAttachment(BuildContext context, Attachment item) async {
  final store = context.read<LearningStore>();
  try {
    final bytes = item.kind == AttachmentKind.code
        ? Uint8List.fromList(utf8.encode(item.code))
        : await store.readFile(item);
    if (bytes == null) throw StateError('No stored bytes');
    final name = item.kind == AttachmentKind.code && !item.name.contains('.')
        ? '${item.name}.${extensionOf(item.language)}'
        : item.name;
    final saved = await FilePicker.saveFile(fileName: name, bytes: bytes);
    if (saved != null && context.mounted) context.showMessage('Saved a copy.');
  } catch (error) {
    debugPrint('Saving a copy failed: $error');
    if (context.mounted) context.showMessage('The copy could not be saved.');
  }
}

/// Opens an attachment: code and images in the app, notes in Notes.
Future<void> openAttachment(BuildContext context, Attachment item) async {
  switch (item.kind) {
    case AttachmentKind.note:
      context.read<NavProvider>().open(AppSection.notes, item.noteId);
    case AttachmentKind.code:
      await showPanel<void>(
        context,
        title: item.name,
        width: 720,
        child: _CodePreview(item),
      );
    case AttachmentKind.file:
      await _previewFile(context, item);
  }
}

Future<void> _previewFile(BuildContext context, Attachment item) async {
  final bytes = await context.read<LearningStore>().readFile(item);
  if (!context.mounted) return;
  if (bytes == null) {
    context.showMessage('This file is no longer stored.');
    return;
  }
  final ending = item.name.split('.').last.toLowerCase();
  final language = languageOfFile(item.name);
  final isText =
      language != null || {'txt', 'md', 'csv', 'log', 'json'}.contains(ending);
  final Widget? preview =
      {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'}.contains(ending)
      ? ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            errorBuilder: (_, _, _) =>
                const Text('This picture cannot be shown.'),
          ),
        )
      : isText
      ? CodeView(
          code: utf8.decode(
            bytes.length > 100000 ? bytes.sublist(0, 100000) : bytes,
            allowMalformed: true,
          ),
          language: language ?? 'Text',
        )
      : null;
  if (preview == null) return exportAttachment(context, item);
  await showPanel<void>(context, title: item.name, width: 720, child: preview);
}

class _CodePreview extends StatelessWidget {
  const _CodePreview(this.item);

  final Attachment item;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CodeView(code: item.code, language: item.language),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: item.code));
              Navigator.pop(context);
              context.showMessage('Code copied.');
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              showCodeForm(context, item.ownerId, item: item);
            },
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
          ),
        ],
      ),
    ],
  );
}

/// Writes or pastes a program and attaches it to [ownerId].
Future<void> showCodeForm(
  BuildContext context,
  String ownerId, {
  Attachment? item,
}) => showPanel(
  context,
  title: item == null ? 'Add a program' : 'Edit program',
  width: 680,
  child: _CodeForm(ownerId, item),
);

class _CodeForm extends StatefulWidget {
  const _CodeForm(this.ownerId, this.item);

  final String ownerId;
  final Attachment? item;

  @override
  State<_CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends State<_CodeForm> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _code = TextEditingController(text: widget.item?.code);
  late String _language = widget.item?.language ?? codeLanguages.first;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'Write or paste some code');
      return;
    }
    final name = _name.text.trim();
    context.read<LearningStore>().attachments.save(
      Attachment(
        id: widget.item?.id,
        ownerId: widget.ownerId,
        kind: AttachmentKind.code,
        name: name.isEmpty ? 'program.${extensionOf(_language)}' : name,
        language: _language,
        code: _code.text,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            flex: 3,
            child: Labelled(
              'Name',
              child: TextField(
                controller: _name,
                decoration: const InputDecoration(hintText: 'Optional'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Labelled(
              'Language',
              child: LanguageField(
                value: _language,
                onChanged: (v) => setState(() => _language = v),
              ),
            ),
          ),
        ],
      ),
      Labelled(
        'Code',
        child: CodeInput(controller: _code, error: _error),
      ),
      SubmitButton(label: 'Save program', onPressed: _submit),
    ],
  );
}

class LanguageField extends StatelessWidget {
  const LanguageField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: codeLanguages.contains(value) ? value : 'Text',
    isExpanded: true,
    items: [
      for (final l in codeLanguages) DropdownMenuItem(value: l, child: Text(l)),
    ],
    onChanged: (v) => onChanged(v!),
  );
}

/// A plain monospace editor.
class CodeInput extends StatelessWidget {
  const CodeInput({super.key, required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 6,
    maxLines: 14,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: TextInputType.multiline,
    style: context.text.bodyMedium!.copyWith(fontFamily: AppTheme.codeFont),
    decoration: InputDecoration(errorText: error),
  );
}

/// Links one of the learner's notes to [ownerId].
Future<void> linkNote(BuildContext context, String ownerId) async {
  final store = context.read<LearningStore>();
  final notes = store.notes.all.where((n) => !n.archived && !n.isEmpty).toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  if (notes.isEmpty) {
    context.showMessage('Write a note first, then link it here.');
    return;
  }
  final picked = await showPanel<Note>(
    context,
    title: 'Link a note',
    child: Builder(
      builder: (context) => Column(
        children: [
          for (final note in notes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconBadge(Icons.sticky_note_2_outlined, size: 32),
              title: Text(note.title.isEmpty ? 'Untitled' : note.title),
              subtitle: Text(Fmt.relativeDay(note.updatedAt)),
              onTap: () => Navigator.pop(context, note),
            ),
        ],
      ),
    ),
  );
  if (picked == null) return;
  await store.attachments.save(
    Attachment(
      ownerId: ownerId,
      kind: AttachmentKind.note,
      name: picked.title.isEmpty ? 'Untitled' : picked.title,
      noteId: picked.id,
    ),
  );
}
