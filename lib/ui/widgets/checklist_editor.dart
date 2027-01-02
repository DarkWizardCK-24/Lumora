import 'package:material_ui/material_ui.dart';

import '../../core/models/check_item.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';
import 'basics.dart';
import 'dialogs.dart';
import 'progress.dart';

/// Ticks, adds, edits, reorders and removes the steps of [items].
///
/// The list is changed in place; [onChanged] should then save its owner.
class ChecklistEditor extends StatefulWidget {
  const ChecklistEditor({
    super.key,
    required this.items,
    required this.onChanged,
    this.onAllDone,
    this.hint = 'Add a step and press Enter',
    this.showProgress = true,
  });

  final List<CheckItem> items;
  final VoidCallback onChanged;

  /// Called when the last open step is ticked.
  final VoidCallback? onAllDone;
  final String hint;
  final bool showProgress;

  @override
  State<ChecklistEditor> createState() => _ChecklistEditorState();
}

class _ChecklistEditorState extends State<ChecklistEditor> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  String? _editingId;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) {
    if (mounted) {
      setState(change);
    } else {
      change();
    }
    widget.onChanged();
  }

  /// Adds one step per line, so a pasted list becomes many steps.
  void _add() {
    final steps = [
      for (final line in _input.text.split('\n'))
        if (line.replaceFirst(_bullet, '').trim() case final text
            when text.isNotEmpty)
          CheckItem(text: text),
    ];
    _input.clear();
    if (steps.isNotEmpty) _change(() => widget.items.addAll(steps));
    _focus.requestFocus();
  }

  static final _bullet = RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+');

  void _toggle(CheckItem item) {
    _change(() => item.done = !item.done);
    if (item.done && widget.items.every((i) => i.done)) {
      widget.onAllDone?.call();
    }
  }

  void _remove(CheckItem item) {
    final at = widget.items.indexOf(item);
    _change(() => widget.items.remove(item));
    context.showMessage(
      'Step removed.',
      action: 'Undo',
      onAction: () => _change(
        () => widget.items.insert(at.clamp(0, widget.items.length), item),
      ),
    );
  }

  void _rename(CheckItem item, String text) {
    if (_editingId != item.id) return;
    _editingId = null;
    _change(() {
      if (text.trim().isNotEmpty) item.text = text.trim();
    });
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
                Expanded(child: ProgressLine(value: items.fraction)),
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
          child: ReorderableListView(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) =>
                _change(() => items.insert(to, items.removeAt(from))),
            children: [
              for (final (i, item) in items.indexed) _row(context, i, item),
            ],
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
                // Many lines are allowed, so that a list can be pasted.
                minLines: 1,
                maxLines: 4,
                onChanged: (text) {
                  if (text.contains('\n')) _add();
                },
                textCapitalization: TextCapitalization.sentences,
                style: context.text.bodyMedium,
                decoration: _plain(widget.hint),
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

  InputDecoration _plain(String? hint) => InputDecoration(
    hintText: hint,
    hintStyle: context.text.bodySmall,
    filled: false,
    isDense: true,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    contentPadding: const EdgeInsets.symmetric(vertical: 6),
  );

  Widget _row(BuildContext context, int index, CheckItem item) => Row(
    key: ValueKey(item.id),
    children: [
      TickCircle(
        done: item.done,
        label: item.text,
        size: 18,
        onTap: () => _toggle(item),
      ),
      Expanded(
        child: _editingId == item.id
            ? _StepField(
                text: item.text,
                decoration: _plain(null),
                onDone: (text) => _rename(item, text),
              )
            : InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _editingId = item.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: DoneText(
                    item.text,
                    done: item.done,
                    style: context.text.bodyMedium,
                  ),
                ),
              ),
      ),
      if (widget.items.length > 1)
        Tooltip(
          message: 'Drag to reorder',
          child: ReorderableDragStartListener(
            index: index,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 16,
                  color: context.colors.inkSoft,
                ),
              ),
            ),
          ),
        ),
      IconButton(
        tooltip: 'Remove step',
        onPressed: () => _remove(item),
        icon: Icon(
          Icons.close_rounded,
          size: 15,
          color: context.colors.inkSoft,
        ),
      ),
    ],
  );
}

/// Edits one step in place. Enter or leaving the field keeps the text.
class _StepField extends StatefulWidget {
  const _StepField({
    required this.text,
    required this.decoration,
    required this.onDone,
  });

  final String text;
  final InputDecoration decoration;
  final ValueChanged<String> onDone;

  @override
  State<_StepField> createState() => _StepFieldState();
}

class _StepFieldState extends State<_StepField> {
  late final _controller = TextEditingController(text: widget.text);
  late final _focus = FocusNode()..addListener(_onFocus);

  void _onFocus() {
    if (!_focus.hasFocus) widget.onDone(_controller.text);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    focusNode: _focus,
    autofocus: true,
    style: context.text.bodyMedium,
    decoration: widget.decoration,
    onSubmitted: widget.onDone,
  );
}
