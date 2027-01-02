import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A text field that saves by itself shortly after typing stops.
class AutosaveField extends StatefulWidget {
  const AutosaveField({
    super.key,
    required this.initial,
    required this.onSave,
    this.hint,
    this.style,
    this.minLines = 1,
    this.maxLines,
    this.expands = false,
    this.plain = false,
  });

  final String initial;
  final ValueChanged<String> onSave;
  final String? hint;
  final TextStyle? style;
  final int minLines;
  final int? maxLines;

  /// Fill the height of the parent.
  final bool expands;

  /// No border or background.
  final bool plain;

  @override
  State<AutosaveField> createState() => _AutosaveFieldState();
}

class _AutosaveFieldState extends State<AutosaveField> {
  late final _controller = TextEditingController(text: widget.initial);
  late String _saved = widget.initial;
  Timer? _timer;

  void _onChanged(String _) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), _save);
  }

  void _save() {
    _timer?.cancel();
    final text = _controller.text;
    if (text == _saved) return;
    _saved = text;
    widget.onSave(text);
  }

  @override
  void dispose() {
    _timer?.cancel();
    final text = _controller.text, onSave = widget.onSave;
    // Saving rebuilds listeners, which is not allowed during dispose.
    if (text != _saved) scheduleMicrotask(() => onSave(text));
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    onChanged: _onChanged,
    style: widget.style,
    minLines: widget.expands ? null : widget.minLines,
    maxLines: widget.expands ? null : widget.maxLines,
    expands: widget.expands,
    textAlignVertical: TextAlignVertical.top,
    textCapitalization: TextCapitalization.sentences,
    decoration: widget.plain
        ? InputDecoration(
            hintText: widget.hint,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            isDense: true,
          )
        : InputDecoration(hintText: widget.hint),
  );
}
