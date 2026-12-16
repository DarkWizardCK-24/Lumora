import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/attachment.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/attachment_service.dart';
import 'form_dialog.dart';

/// A tick-list for a milestone, target or day. Type an item and press Enter to add it.
class ChecklistView extends ConsumerStatefulWidget {
  const ChecklistView({super.key, required this.parentType, required this.parentId, this.hint = 'Add a step and press Enter'});
  final String parentType, parentId, hint;

  @override
  ConsumerState<ChecklistView> createState() => _ChecklistViewState();
}

class _ChecklistViewState extends ConsumerState<ChecklistView> {
  final _ctl = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _add(List<ChecklistItem> items) async {
    final t = _ctl.text.trim();
    if (t.isEmpty) return;
    _ctl.clear();
    await ref.read(repoProvider).saveChecklistItem(ChecklistItem(
        parentType: widget.parentType, parentId: widget.parentId, text: t, position: items.length));
    _focus.requestFocus();
  }

  Future<void> _edit(ChecklistItem i) async {
    final v = await showForm(context,
        title: 'Edit step',
        submitLabel: 'Save',
        fields: const [FText('text', 'Step', required: true, multiline: true)],
        initial: {'text': i.text});
    if (v == null) return;
    final t = (v['text'] as String).trim();
    if (t.isEmpty || t == i.text) return;
    i.text = t;
    await ref.read(repoProvider).saveChecklistItem(i);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(checklistProvider((widget.parentType, widget.parentId))).value ?? const <ChecklistItem>[];
    final repo = ref.read(repoProvider);
    final done = items.where((i) => i.done).length;
    final primary = Theme.of(context).colorScheme.primary;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (items.isNotEmpty) ...[
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: done / items.length),
                duration: const Duration(milliseconds: 400),
                builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 7, color: done == items.length ? Palette.success : primary, backgroundColor: primary.withValues(alpha: 0.12)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$done/${items.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
      ],
      for (final i in items)
        Dismissible(
          key: ValueKey(i.id),
          direction: DismissDirection.endToStart,
          background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              color: Palette.danger.withValues(alpha: 0.15),
              child: const Icon(Icons.delete_outline, color: Palette.danger)),
          onDismissed: (_) => repo.deleteChecklistItem(i.id),
          child: CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: i.done,
            onChanged: (v) {
              i.done = v == true;
              repo.saveChecklistItem(i);
            },
            title: Text(i.text, style: TextStyle(decoration: i.done ? TextDecoration.lineThrough : null, color: i.done ? Palette.muted : null)),
            secondary: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(i)),
              IconButton(tooltip: 'Remove', icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => repo.deleteChecklistItem(i.id)),
            ]),
          ),
        ),
      const SizedBox(height: 6),
      TextField(
        controller: _ctl,
        focusNode: _focus,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _add(items),
        decoration: InputDecoration(
          hintText: widget.hint,
          isDense: true,
          prefixIcon: const Icon(Icons.add_task_rounded, size: 20),
          suffixIcon: IconButton(tooltip: 'Add', icon: const Icon(Icons.add_circle_rounded), onPressed: () => _add(items)),
        ),
      ),
    ]);
  }
}
