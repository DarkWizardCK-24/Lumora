import '../../ui.dart';
import 'note_editor.dart';

enum NoteFilter {
  all('All'),
  favourites('Favourites'),
  topics('Topics'),
  days('Day notes'),
  archive('Archive');

  const NoteFilter(this.label);
  final String label;
}

/// Notes with instant search. The editor sits beside the list on wide screens.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _search = TextEditingController();
  NoteFilter _filter = NoteFilter.all;
  String? _tag;
  String? _selectedId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Note> _visible(LearningStore store) {
    final query = _search.text.trim();
    return store.notes.all.where((n) {
      final inFilter = switch (_filter) {
        NoteFilter.all => !n.archived,
        NoteFilter.favourites => n.favourite && !n.archived,
        NoteFilter.topics => n.topicId != null && !n.archived,
        NoteFilter.days => n.dayKey != null && !n.archived,
        NoteFilter.archive => n.archived,
      };
      return inFilter &&
          (_tag == null || n.tags.contains(_tag)) &&
          (query.isEmpty || n.matches(query));
    }).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  void _open(Note note, bool sideBySide) => sideBySide
      ? setState(() => _selectedId = note.id)
      : context.read<NavProvider>().open(AppSection.notes, note.id);

  Future<void> _create(bool sideBySide) async {
    final note = Note();
    await context.read<LearningStore>().notes.save(note);
    if (mounted) _open(note, sideBySide);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final store = context.watch<LearningStore>();
      final sideBySide = box.maxWidth >= 760;
      final linked = store.notes[context.watch<NavProvider>().detailId];
      if (linked != null && !sideBySide) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: NoteEditor(key: ValueKey(linked.id), note: linked),
        );
      }
      final gutter = context.isCompact ? 14.0 : 24.0;
      final notes = _visible(store);
      final list = _list(context, store, notes, sideBySide);
      final selected = store.notes[_selectedId] ?? linked ?? notes.firstOrNull;
      return Padding(
        padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
        child: Column(
          children: [
            PageHeader(
              title: 'Notes',
              actions: [
                PrimaryAction(
                  label: 'New note',
                  onPressed: () => _create(sideBySide),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: !sideBySide
                  ? list
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 300, child: list),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: AppCard(
                              child: selected == null
                                  ? const Center(
                                      child: EmptyState(
                                        icon: Icons.sticky_note_2_outlined,
                                        title: 'No note open',
                                        message:
                                            'Pick one from the list or '
                                            'start a new note.',
                                      ),
                                    )
                                  : NoteEditor(
                                      key: ValueKey(selected.id),
                                      note: selected,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      );
    },
  );

  Widget _list(
    BuildContext context,
    LearningStore store,
    List<Note> notes,
    bool sideBySide,
  ) {
    final tags = {for (final n in store.notes.all) ...n.tags}.toList()..sort();
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search notes',
            prefixIcon: Icon(Icons.search_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final f in NoteFilter.values)
              ChoiceChip(
                label: Text(f.label),
                selected: f == _filter,
                onSelected: (_) => setState(() => _filter = f),
              ),
            for (final tag in tags)
              FilterChip(
                label: Text('#$tag'),
                selected: tag == _tag,
                onSelected: (on) => setState(() => _tag = on ? tag : null),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (notes.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: store.notes.length == 0 ? 'No notes yet' : 'No match',
            message: store.notes.length == 0
                ? 'Write down what you learn. Notes save as you type.'
                : 'Try another word or filter.',
          ),
        for (final (i, note) in notes.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Appear(
              key: ValueKey(note.id),
              index: i,
              child: _NoteCard(
                note: note,
                selected: sideBySide && note.id == _selectedId,
                onTap: () => _open(note, sideBySide),
              ),
            ),
          ),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final Note note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    borderColor: selected ? context.colors.mark : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                note.title.isEmpty ? 'Untitled' : note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall,
              ),
            ),
            if (note.favourite)
              Icon(
                Icons.star_rounded,
                size: 16,
                color: context.colors.highlight,
              ),
          ],
        ),
        if (note.body.trim().isNotEmpty)
          Text(
            note.body.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            Pill(Fmt.relativeDay(note.updatedAt)),
            for (final tag in note.tags) Pill('#$tag', color: context.accent),
          ],
        ),
      ],
    ),
  );
}
