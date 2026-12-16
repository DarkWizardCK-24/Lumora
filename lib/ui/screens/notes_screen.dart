import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/responsive.dart';
import '../widgets/empty_state.dart';
import '../widgets/new_action_scope.dart';
import '../widgets/note_editor.dart';

enum _Filter { all, favorites, archived }

/// A note's accent colour, stable per note so the grid feels colourful but calm.
Color noteAccent(Note n) {
  const cs = [Color(0xFF4F46E5), Color(0xFF0EA5E9), Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF14B8A6), Color(0xFFF97316)];
  return cs[n.id.codeUnits.fold<int>(0, (a, b) => a + b) % cs.length];
}

String _preview(String body) => body
    .replaceAll(RegExp(r'```[\s\S]*?```'), ' code ')
    .replaceAll(RegExp(r'^[#>\-\*\d\.\[\]xX ]+', multiLine: true), '')
    .replaceAll(RegExp(r'[*`]'), '')
    .replaceAll('\n', ' ')
    .trim();

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});
  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String query = '';
  _Filter filter = _Filter.all;
  Note? editing; // desktop detail pane
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _new() {
    final n = Note(title: '');
    if (Responsive.isCompact(context)) {
      _openFull(n);
    } else {
      setState(() => editing = n);
    }
  }

  void _openFull(Note n) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Note'), scrolledUnderElevation: 0),
        body: SafeArea(child: NoteEditor(key: ValueKey(n.id), note: n, onClose: () => Navigator.of(context).pop())),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesProvider(query));
    final wide = !Responsive.isCompact(context);
    return NewActionScope(
      onNew: _new,
      child: notes.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (all) {
          final live = all.where((n) => !n.archived).toList();
          final favCount = live.where((n) => n.favorite).length;
          final archCount = all.length - live.length;
          var list = switch (filter) {
            _Filter.all => live,
            _Filter.favorites => live.where((n) => n.favorite).toList(),
            _Filter.archived => all.where((n) => n.archived).toList(),
          };
          list = [...list]..sort((a, b) => a.favorite == b.favorite ? b.updatedAt.compareTo(a.updatedAt) : (a.favorite ? -1 : 1));
          Widget chip(String label, IconData icon, _Filter f, int count) {
            final sel = filter == f;
            final c = Theme.of(context).colorScheme.primary;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                selected: sel,
                avatar: Icon(icon, size: 16, color: sel ? c : Palette.muted),
                label: Text('$label · $count'),
                selectedColor: c.withValues(alpha: 0.14),
                onSelected: (_) => setState(() => filter = f),
              ),
            );
          }

          final header = Padding(
            padding: EdgeInsets.fromLTRB(wide ? 20 : 16, 16, wide ? 12 : 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: Grads.brand), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Notes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                    Text('${live.length} note${live.length == 1 ? '' : 's'}', style: const TextStyle(color: Palette.muted, fontSize: 12.5)),
                  ]),
                ),
                IconButton.filled(tooltip: 'New note', onPressed: _new, icon: const Icon(Icons.add_rounded)),
              ]),
              const SizedBox(height: 14),
              TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: 'Search titles, text and tags',
                    suffixIcon: query.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() {
                      query = '';
                      _search.clear();
                    })),
                  ),
                  controller: _search,
                  onChanged: (v) => setState(() => query = v)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  chip('All', Icons.notes_rounded, _Filter.all, live.length),
                  chip('Favorites', Icons.star_rounded, _Filter.favorites, favCount),
                  chip('Archived', Icons.inventory_2_outlined, _Filter.archived, archCount),
                ]),
              ),
            ]),
        );
          final listPane = CustomScrollView(slivers: [
            SliverToBoxAdapter(child: header),
            if (list.isEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 340,
                  child: EmptyState(
                    icon: Icons.sticky_note_2_outlined,
                    title: all.isEmpty ? 'Your notebook is empty' : 'No notes found',
                    message: all.isEmpty ? 'Capture what you learn. Notes save automatically as you type.' : 'Try a different search or filter.',
                    action: all.isEmpty ? FilledButton.icon(onPressed: _new, icon: const Icon(Icons.add_rounded), label: const Text('Write your first note')) : null),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(wide ? 20 : 16, 6, wide ? 12 : 16, 96),
                sliver: SliverList.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (c, i) {
                    final n = list[i];
                    return _NoteCard(n, selected: wide && editing?.id == n.id, onTap: () => wide ? setState(() => editing = n) : _openFull(n));
                  },
                ),
              ),
          ]);
          if (!wide) return listPane;
          return Row(children: [
            SizedBox(width: 410, child: listPane),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 20, 16),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: editing == null
                      ? const EmptyState(icon: Icons.auto_stories_outlined, title: 'Select or create a note', message: 'Your notes live on this device and are searchable instantly.')
                      : NoteEditor(key: ValueKey(editing!.id), note: editing!, onClose: () => setState(() => editing = null)),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.n, {required this.selected, required this.onTap});
  final Note n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = noteAccent(n);
    final body = _preview(n.body);
    return Card(
      elevation: selected ? 6 : 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: selected ? accent : accent.withValues(alpha: 0.14), width: selected ? 1.8 : 1)),
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 5, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Expanded(child: Text(n.title.isEmpty ? 'Untitled' : n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    if (n.favorite) const Icon(Icons.star_rounded, size: 18, color: Palette.warning),
                  ]),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Palette.muted, fontSize: 12.5, height: 1.35)),
                  ],
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    for (final t in n.tagList.take(3))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                        child: Text('#$t', style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    Text(fmtDateTime(fromMs(n.updatedAt)), style: const TextStyle(color: Palette.muted, fontSize: 11)),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
