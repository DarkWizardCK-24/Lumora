import 'package:material_ui/material_ui.dart';

import '../../core/models/check_item.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';
import 'basics.dart';
import 'progress.dart';

/// Ticks, adds, edits and removes the steps of [items].
///
/// The list is changed in place; [onChanged] should then save its owner.
class ChecklistEditor extends StatefulWidget {
  const ChecklistEditor({
    super.key,
    required this.items,
    required this.onChanged,
    this.hint = 'Add a step and press Enter',
    this.showProgress = true,
  });

  final List<CheckItem> items;
  final VoidCallback onChanged;
  final String hint;
  final bool showProgress;

  @override
  State<ChecklistEditor> createState() => _ChecklistEditorState();
}

class _ChecklistEditorState extends State<ChecklistEditor> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) {
    setState(change);
    widget.onChanged();
  }

  void _add() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _change(() => widget.items.add(CheckItem(text: text)));
    _input.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showProgress && items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: ProgressLine(
                    value: items.fraction,
                    color: context.colors.success,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${items.doneCount}/${items.length}',
                  style: context.text.labelMedium,
                ),
              ],
            ),
          ),
        AnimatedSize(
          duration: Motion.normal(context),
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: Column(
            children: [for (final item in items) _row(context, item)],
          ),
        ),
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.add_rounded,
                size: 22,
                color: context.colors.inkSoft,
              ),
            ),
            Expanded(
              child: TextField(
                controller: _input,
                focusNode: _focus,
                onSubmitted: (_) => _add(),
                textCapitalization: TextCapitalization.sentences,
                style: context.text.bodyMedium,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: context.text.bodySmall,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Add step',
              onPressed: _add,
              icon: const Icon(Icons.keyboard_return_rounded, size: 18),
            ),
          ],
        ),
      ],
    );
  }

  Widget _row(BuildContext context, CheckItem item) => Dismissible(
    key: ValueKey(item.id),
    background: ColoredBox(
      color: context.colors.danger.withValues(alpha: 0.12),
    ),
    onDismissed: (_) => _change(() => widget.items.remove(item)),
    child: Row(
      children: [
        TickCircle(
          done: item.done,
          label: item.text,
          size: 18,
          onTap: () => _change(() => item.done = !item.done),
        ),
        Expanded(
          child: DoneText(
            item.text,
            done: item.done,
            style: context.text.bodyMedium,
          ),
        ),
        IconButton(
          tooltip: 'Remove step',
          onPressed: () => _change(() => widget.items.remove(item)),
          icon: Icon(
            Icons.close_rounded,
            size: 15,
            color: context.colors.inkSoft,
          ),
        ),
      ],
    ),
  );
}
