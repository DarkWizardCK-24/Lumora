import 'dart:typed_data';

import '../flows/attachment_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

/// Code, files and linked notes of one owner in a single list.
class AttachmentsPanel extends StatelessWidget {
  const AttachmentsPanel({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in context.watch<LearningStore>().attachmentsOf(ownerId))
        AttachmentRow(key: ValueKey(item.id), item: item),
      _Buttons([
        (
          Icons.attach_file_rounded,
          'Files',
          () => attachFiles(context, ownerId),
        ),
        (Icons.code_rounded, 'Code', () => showCodeForm(context, ownerId)),
        (
          Icons.sticky_note_2_outlined,
          'Note',
          () => linkNote(context, ownerId),
        ),
      ]),
    ],
  );
}

/// The code practised for one owner, readable without opening it.
class CodeCard extends StatelessWidget {
  const CodeCard({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    final items = context
        .watch<LearningStore>()
        .attachmentsOf(ownerId)
        .where((a) => a.kind == AttachmentKind.code)
        .toList();
    return TitledCard(
      title: 'Code I practised',
      count: items.isEmpty ? null : '${items.length}',
      children: [
        if (items.isEmpty)
          Text(
            'Write or paste a program, or attach your code files.',
            style: context.text.bodySmall,
          ),
        for (final item in items) ...[
          AttachmentRow(key: ValueKey(item.id), item: item),
          Padding(
            padding: const EdgeInsets.only(right: 4, bottom: 10),
            child: _CodePeek(item),
          ),
        ],
        _Buttons([
          (
            Icons.code_rounded,
            'Write code',
            () => showCodeForm(context, ownerId),
          ),
          (
            Icons.upload_file_rounded,
            'Attach code files',
            () => attachFiles(context, ownerId, asCode: true),
          ),
        ]),
      ],
    );
  }
}

/// The first lines of a program, with the rest one tap away.
class _CodePeek extends StatefulWidget {
  const _CodePeek(this.item);

  final Attachment item;

  @override
  State<_CodePeek> createState() => _CodePeekState();
}

class _CodePeekState extends State<_CodePeek> {
  static const _lines = 8;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final lines = widget.item.code.trimRight().split('\n');
    final long = lines.length > _lines;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CodeView(
          code: (_all ? lines : lines.take(_lines)).join('\n'),
          language: widget.item.language,
        ),
        if (long)
          TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(_all ? 'Show less' : 'Show all ${lines.length} lines'),
          ),
      ],
    );
  }
}

/// Pictures, documents and linked notes of one owner.
class FilesCard extends StatelessWidget {
  const FilesCard({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    final items = context
        .watch<LearningStore>()
        .attachmentsOf(ownerId)
        .where((a) => a.kind != AttachmentKind.code)
        .toList();
    return TitledCard(
      title: 'Files and written notes',
      count: items.isEmpty ? null : '${items.length}',
      children: [
        if (items.isEmpty)
          Text(
            'Attach a photo of your notebook, a PDF or any other file.',
            style: context.text.bodySmall,
          ),
        for (final item in items)
          AttachmentRow(key: ValueKey(item.id), item: item),
        _Buttons([
          (
            Icons.attach_file_rounded,
            'Attach files',
            () => attachFiles(context, ownerId),
          ),
          (
            Icons.sticky_note_2_outlined,
            'Link a note',
            () => linkNote(context, ownerId),
          ),
        ]),
      ],
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons(this.buttons);

  final List<(IconData, String, VoidCallback)> buttons;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final (icon, label, onPressed) in buttons)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: onPressed,
            icon: Icon(icon, size: 16),
            label: Text(label),
          ),
      ],
    ),
  );
}

/// One attachment. Tap to open it.
class AttachmentRow extends StatelessWidget {
  const AttachmentRow({super.key, required this.item});

  final Attachment item;

  Future<void> _delete(BuildContext context) async {
    final store = context.read<LearningStore>();
    final sure =
        item.kind == AttachmentKind.note ||
        await confirm(
          context,
          title: 'Delete ${item.name}?',
          message: 'The stored copy is removed from Lumora for good.',
          action: 'Delete',
        );
    if (sure) await store.deleteAttachments([item]);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, caption) = switch (item.kind) {
      AttachmentKind.file => (
        Icons.insert_drive_file_outlined,
        Fmt.bytes(item.size),
      ),
      AttachmentKind.code => (Icons.code_rounded, item.language),
      AttachmentKind.note => (Icons.sticky_note_2_outlined, 'Linked note'),
    };
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openAttachment(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            isPicture(item) ? _Thumbnail(item) : IconBadge(icon, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  Text(caption, style: context.text.bodySmall),
                ],
              ),
            ),
            ActionMenu([
              if (item.kind == AttachmentKind.code)
                menuAction(
                  Icons.edit_outlined,
                  'Edit',
                  () => showCodeForm(context, item.ownerId, item: item),
                ),
              if (item.kind != AttachmentKind.note)
                menuAction(
                  Icons.download_rounded,
                  'Save a copy',
                  () => exportAttachment(context, item),
                ),
              menuAction(
                Icons.delete_outline_rounded,
                item.kind == AttachmentKind.note ? 'Unlink' : 'Delete',
                () => _delete(context),
                danger: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// A small preview of an attached picture.
class _Thumbnail extends StatefulWidget {
  const _Thumbnail(this.item);

  final Attachment item;

  @override
  State<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<_Thumbnail> {
  late final Future<Uint8List?> _bytes = context.read<LearningStore>().readFile(
    widget.item,
  );

  @override
  Widget build(BuildContext context) {
    const fallback = IconBadge(Icons.image_outlined, size: 36);
    return FutureBuilder(
      future: _bytes,
      builder: (context, snapshot) => switch (snapshot.data) {
        final bytes? => ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            width: 36,
            height: 36,
            cacheWidth: 108,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          ),
        ),
        null => fallback,
      },
    );
  }
}
