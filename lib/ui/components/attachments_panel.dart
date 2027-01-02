import '../flows/attachment_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

/// Files, programs and linked notes of one owner, with buttons to add more.
class AttachmentsPanel extends StatelessWidget {
  const AttachmentsPanel({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final items = store.attachmentsOf(ownerId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items) _row(context, store, item),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            TextButton.icon(
              onPressed: () => attachFile(context, ownerId),
              icon: const Icon(Icons.attach_file_rounded, size: 16),
              label: const Text('File'),
            ),
            TextButton.icon(
              onPressed: () => showCodeForm(context, ownerId),
              icon: const Icon(Icons.code_rounded, size: 16),
              label: const Text('Program'),
            ),
            TextButton.icon(
              onPressed: () => linkNote(context, ownerId),
              icon: const Icon(Icons.sticky_note_2_outlined, size: 16),
              label: const Text('Note'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _row(BuildContext context, LearningStore store, Attachment item) {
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
            IconBadge(icon, size: 32),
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
              if (item.kind != AttachmentKind.note)
                menuAction(
                  Icons.download_rounded,
                  'Save a copy',
                  () => exportAttachment(context, item),
                ),
              menuAction(
                Icons.delete_outline_rounded,
                item.kind == AttachmentKind.note ? 'Unlink' : 'Delete',
                () => _delete(context, store, item),
                danger: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    LearningStore store,
    Attachment item,
  ) async {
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
}
