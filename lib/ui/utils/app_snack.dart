import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/colors/app_colors.dart';

OverlayEntry? _entry;
Timer? _timer;

/// A floating toast pill that slides in from the top, replaces the stock snackbar and
/// dismisses itself. [error] turns it red, [info] blue; an optional action (e.g. Undo) sits on the right.
void toast(BuildContext context, String message,
    {bool error = false, bool info = false, String? actionLabel, VoidCallback? onAction}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _remove();
  final kind = error ? _Kind.error : (info ? _Kind.info : _Kind.success);
  late final OverlayEntry entry;
  final key = GlobalKey<_ToastCardState>();
  void close() {
    _timer?.cancel();
    final st = key.currentState;
    if (st == null) {
      if (_entry == entry) _remove();
      return;
    }
    st.hide().whenComplete(() {
      if (_entry == entry) _remove();
    });
  }

  entry = OverlayEntry(
    builder: (_) => _ToastCard(key: key, message: message, kind: kind, actionLabel: actionLabel, onAction: onAction, onClose: close),
  );
  _entry = entry;
  overlay.insert(entry);
  _timer = Timer(Duration(milliseconds: actionLabel != null ? 5000 : (error ? 4200 : 2600)), close);
}

void _remove() {
  _timer?.cancel();
  _entry?.remove();
  _entry = null;
}

enum _Kind { success, error, info }

class _ToastCard extends StatefulWidget {
  const _ToastCard({super.key, required this.message, required this.kind, required this.onClose, this.actionLabel, this.onAction});
  final String message;
  final _Kind kind;
  final String? actionLabel;
  final VoidCallback? onAction, onClose;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), reverseDuration: const Duration(milliseconds: 200))..forward();

  Future<void> hide() => _c.reverse();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (widget.kind) {
      _Kind.success => (Palette.success, Icons.check_rounded),
      _Kind.error => (Palette.danger, Icons.error_outline_rounded),
      _Kind.info => (Palette.brandBlue, Icons.info_outline_rounded),
    };
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: FadeTransition(
              opacity: _c,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, -0.8), end: Offset.zero).animate(curve),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 460),
                    padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14192E),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: color.withValues(alpha: 0.45)),
                      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 8)), const BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: Icon(icon, size: 18, color: color),
                      ),
                      const SizedBox(width: 10),
                      Flexible(child: Text(widget.message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5))),
                      if (widget.actionLabel != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFF9DB1FF), minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10)),
                          onPressed: () {
                            widget.onAction?.call();
                            widget.onClose?.call();
                          },
                          child: Text(widget.actionLabel!, style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                      const SizedBox(width: 2),
                      InkResponse(onTap: widget.onClose, radius: 16, child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 16, color: Color(0x99FFFFFF)))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
