import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/utils/pickers.dart';
import '../utils/app_snack.dart';
import 'confirmation_dialog.dart';
import 'pill.dart';
import 'simple_markdown.dart';

class NoteEditor extends ConsumerStatefulWidget {
  const NoteEditor({super.key, required this.note, required this.onClose});
  final Note note;
  final VoidCallback onClose;
  @override
  ConsumerState<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends ConsumerState<NoteEditor> {
  late final _title = TextEditingController(text: widget.note.title);
  late final _body = TextEditingController(text: widget.note.body);
  late final _tags = TextEditingController(text: widget.note.tags);
  Timer? _debounce;
  bool _dirty = false, _preview = false, _failed = false, _exists = false;
  late final repo = ref.read(repoProvider);

  @override
  void initState() {
    super.initState();
    _exists = widget.note.updatedAt != widget.note.createdAt || widget.note.title.isNotEmpty || widget.note.body.isNotEmpty;
  }

  void _changed() {
    setState(() {
      _dirty = true;
      _failed = false;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), save);
  }

  bool get _blank => _title.text.trim().isEmpty && _body.text.trim().isEmpty;

  Future<void> save() async {
    _debounce?.cancel();
    if (!_dirty || (_blank && !_exists)) return;
    final n = widget.note
      ..title = _title.text.trim().isEmpty ? 'Untitled' : _title.text.trim()
      ..body = _body.text
      ..tags = _tags.text;
    try {
      await repo.saveNote(n);
      _exists = true;
      if (mounted) setState(() => _dirty = false);
    } catch (e) {
      // Keep the content in the editor and tell the user — never drop it silently.
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_dirty && !(_blank && !_exists)) {
      // Last-chance save so navigating away never loses text.
      final n = widget.note
        ..title = _title.text.trim().isEmpty ? 'Untitled' : _title.text.trim()
        ..body = _body.text
        ..tags = _tags.text;
      unawaited(repo.saveNote(n));
    }
    _title.dispose();
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  /// Wraps the selection (or inserts at the cursor) with Markdown, for the toolbar.
  void _wrap(String before, [String after = '']) {
    final t = _body.text;
    final sel = _body.selection.isValid ? _body.selection : TextSelection.collapsed(offset: t.length);
    final picked = sel.textInside(t);
    final out = '$before$picked$after';
    _body.value = TextEditingValue(
      text: t.replaceRange(sel.start, sel.end, out),
      selection: picked.isEmpty ? TextSelection.collapsed(offset: sel.start + before.length) : TextSelection(baseOffset: sel.start, extentOffset: sel.start + out.length),
    );
    _changed();
  }

  /// Prefixes every selected line (headings, lists, quotes, checkboxes).
  void _linePrefix(String prefix) {
    final t = _body.text;
    final sel = _body.selection.isValid ? _body.selection : TextSelection.collapsed(offset: t.length);
    final start = t.lastIndexOf('\n', sel.start == 0 ? 0 : sel.start - 1) + 1;
    final end = sel.end;
    final block = t.substring(start, end).split('\n').map((l) => '$prefix$l').join('\n');
    _body.value = TextEditingValue(text: t.replaceRange(start, end, block), selection: TextSelection.collapsed(offset: start + block.length));
    _changed();
  }

  Widget _tool(IconData icon, String tip, VoidCallback onTap) => IconButton(
        tooltip: tip,
        onPressed: _preview ? null : onTap,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 19),
      );

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(snapshotProvider).value;
    final n = widget.note;
    final primary = Theme.of(context).colorScheme.primary;
    final words = _body.text.trim().isEmpty ? 0 : _body.text.trim().split(RegExp(r'\s+')).length;
    final statusColor = _failed ? Palette.danger : _dirty ? Palette.warning : Palette.success;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.keyS, control: true): save},
      child: Focus(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _title,
                  onChanged: (_) => _changed(),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                  decoration: const InputDecoration(hintText: 'Untitled note', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false),
                ),
              ),
              IconButton(
                  tooltip: n.favorite ? 'Remove from favorites' : 'Add to favorites',
                  icon: Icon(n.favorite ? Icons.star_rounded : Icons.star_outline_rounded, color: n.favorite ? Palette.warning : null),
                  onPressed: () async {
                    n.favorite = !n.favorite;
                    _dirty = true;
                    await save();
                    if (mounted) setState(() {});
                  }),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  await save();
                  if (!context.mounted) return;
                  if (v == 'archive') {
                    n.archived = !n.archived;
                    await repo.saveNote(n);
                    if (context.mounted) toast(context, n.archived ? 'Note archived' : 'Note restored', info: true);
                    widget.onClose();
                  } else if (v == 'delete' && await confirm(context, 'Delete note?', 'This cannot be undone.')) {
                    _dirty = false;
                    await repo.deleteNote(n.id);
                    if (context.mounted) toast(context, 'Note deleted');
                    widget.onClose();
                  } else if (v == 'close') {
                    widget.onClose();
                  }
                },
                itemBuilder: (c) => [
                  PopupMenuItem(value: 'archive', child: Text(n.archived ? 'Restore' : 'Archive')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  const PopupMenuItem(value: 'close', child: Text('Close')),
                ],
              ),
            ]),
            Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Pill(_failed ? 'Save failed — content kept' : _dirty ? 'Saving…' : 'Saved', color: statusColor, icon: _failed ? Icons.error_outline : _dirty ? Icons.sync_rounded : Icons.check_circle_outline),
              Text('$words words', style: const TextStyle(color: Palette.muted, fontSize: 12)),
              if (snap != null)
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String?>(
                    initialValue: n.goalId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Target', isDense: true, prefixIcon: Icon(Icons.flag_outlined, size: 18)),
                    items: [const DropdownMenuItem(value: null, child: Text('None')), for (final e in goalOptions(snap).entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) {
                      n.goalId = v;
                      _changed();
                    },
                  ),
                ),
              SizedBox(
                width: 190,
                child: TextField(controller: _tags, onChanged: (_) => _changed(), decoration: const InputDecoration(labelText: 'Tags', hintText: 'comma separated', isDense: true, prefixIcon: Icon(Icons.tag_rounded, size: 18))),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _tool(Icons.title_rounded, 'Heading', () => _linePrefix('## ')),
                      _tool(Icons.format_bold_rounded, 'Bold', () => _wrap('**', '**')),
                      _tool(Icons.format_italic_rounded, 'Italic', () => _wrap('*', '*')),
                      _tool(Icons.code_rounded, 'Code', () => _wrap('`', '`')),
                      _tool(Icons.data_object_rounded, 'Code block', () => _wrap('```\n', '\n```')),
                      _tool(Icons.format_list_bulleted_rounded, 'Bulleted list', () => _linePrefix('- ')),
                      _tool(Icons.format_list_numbered_rounded, 'Numbered list', () => _linePrefix('1. ')),
                      _tool(Icons.checklist_rounded, 'Checklist', () => _linePrefix('- [ ] ')),
                      _tool(Icons.format_quote_rounded, 'Quote', () => _linePrefix('> ')),
                    ]),
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact, minimumSize: WidgetStatePropertyAll(Size(0, 34))),
                  segments: const [
                    ButtonSegment(value: false, icon: Icon(Icons.edit_outlined, size: 16), label: Text('Write')),
                    ButtonSegment(value: true, icon: Icon(Icons.visibility_outlined, size: 16), label: Text('Preview')),
                  ],
                  selected: {_preview},
                  onSelectionChanged: (v) => setState(() => _preview = v.first),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _preview
                  ? SingleChildScrollView(padding: const EdgeInsets.only(right: 8, bottom: 16), child: _body.text.trim().isEmpty ? const Text('Nothing to preview yet.', style: TextStyle(color: Palette.muted)) : SimpleMarkdown(_body.text))
                  : TextField(
                      controller: _body,
                      onChanged: (_) => _changed(),
                      expands: true,
                      maxLines: null,
                      minLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      keyboardType: TextInputType.multiline,
                      style: const TextStyle(height: 1.55, fontSize: 14.5),
                      decoration: const InputDecoration(hintText: 'Start writing… use the toolbar or Markdown: # heading, **bold**, - list, - [ ] task'),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
