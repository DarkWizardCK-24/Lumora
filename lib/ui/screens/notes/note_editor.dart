import '../../ui.dart';

/// Title, body and tags of one note. Everything saves by itself.
class NoteEditor extends StatelessWidget {
  const NoteEditor({super.key, required this.note});

  final Note note;

  Future<void> _delete(BuildContext context) async {
    final store = context.read<LearningStore>();
    final nav = context.read<NavProvider>();
    final sure = await confirm(
      context,
      title: 'Delete this note?',
      message: 'It cannot be brought back. Archive it to keep it out of sight.',
      action: 'Delete note',
    );
    if (!sure) return;
    if (nav.detailId == note.id) nav.back();
    await store.deleteAttachments(
      store.attachments.all.where((a) => a.noteId == note.id),
    );
    await store.notes.delete(note);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final nav = context.watch<NavProvider>();
    void save(VoidCallback change) {
      // A delayed autosave must not bring a deleted note back.
      if (store.notes[note.id] == null) return;
      change();
      store.notes.save(note..updatedAt = Clock.now());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (nav.detailId != null)
              IconButton(
                tooltip: 'Back',
                onPressed: nav.back,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            Expanded(
              child: Text(
                'Saved ${Fmt.inlineDay(note.updatedAt)}',
                style: context.text.labelSmall,
              ),
            ),
            IconButton(
              tooltip: note.favourite ? 'Remove favourite' : 'Favourite',
              onPressed: () => save(() => note.favourite = !note.favourite),
              icon: AnimatedSwitcher(
                duration: Motion.quick(context),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Icon(
                  key: ValueKey(note.favourite),
                  note.favourite
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: note.favourite ? context.colors.highlight : null,
                ),
              ),
            ),
            IconButton(
              tooltip: note.archived ? 'Move out of archive' : 'Archive',
              onPressed: () => save(() => note.archived = !note.archived),
              icon: Icon(
                note.archived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
            ),
            IconButton(
              tooltip: 'Delete note',
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AutosaveField(
          initial: note.title,
          hint: 'Title',
          plain: true,
          maxLines: 2,
          style: context.text.headlineSmall,
          onSave: (text) => save(() => note.title = text),
        ),
        const SizedBox(height: 8),
        _TagEditor(
          tags: note.tags,
          onAdd: (tag) => save(() => note.tags.add(tag)),
          onRemove: (tag) => save(() => note.tags.remove(tag)),
        ),
        if (store.topics[note.topicId] case final topic?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => nav.open(AppSection.targets, topic.id),
              icon: const Icon(Icons.topic_rounded, size: 16),
              label: Text(
                'Open the topic',
                style: context.text.labelMedium!.copyWith(
                  color: context.accent,
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Expanded(
          child: AutosaveField(
            initial: note.body,
            hint: 'Start writing...',
            plain: true,
            expands: true,
            style: context.text.bodyLarge,
            onSave: (text) => save(() => note.body = text),
          ),
        ),
      ],
    );
  }
}

class _TagEditor extends StatefulWidget {
  const _TagEditor({
    required this.tags,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> tags;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<_TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<_TagEditor> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final tag = _input.text.trim().replaceAll(RegExp(r'^#|\s+'), '');
    if (tag.isNotEmpty && !widget.tags.contains(tag)) widget.onAdd(tag);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final tag in widget.tags)
        InputChip(
          label: Text('#$tag'),
          deleteButtonTooltipMessage: 'Remove tag',
          onDeleted: () => widget.onRemove(tag),
        ),
      SizedBox(
        width: 110,
        child: TextField(
          controller: _input,
          onSubmitted: (_) => _add(),
          style: context.text.bodySmall,
          decoration: InputDecoration(
            hintText: '+ Add tag',
            hintStyle: context.text.bodySmall,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
      ),
    ],
  );
}
