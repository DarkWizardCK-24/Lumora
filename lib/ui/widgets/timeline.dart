import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';

/// One stop on a vertical timeline: a [node] on a line, with [child] beside it.
class TimelineEntry extends StatelessWidget {
  const TimelineEntry({
    super.key,
    required this.node,
    required this.child,
    this.leading,
    this.isFirst = false,
    this.isLast = false,
    this.passed = false,
    this.previousPassed = false,
  });

  final Widget node;
  final Widget child;

  /// For example the time, shown left of the line.
  final Widget? leading;
  final bool isFirst;
  final bool isLast;

  /// Colours the line below the node, to show how far the learner has come.
  final bool passed;

  /// Colours the short line above the node.
  final bool previousPassed;

  static const _nodeTop = 8.0;
  static const _nodeSize = 38.0;

  /// Empty rim of a node, which the line runs into.
  static const _rim = 5.0;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leading != null)
          SizedBox(
            width: 62,
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: leading,
            ),
          ),
        SizedBox(
          width: _nodeSize,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              if (!isFirst)
                Positioned(
                  top: 0,
                  height: _nodeTop + _rim,
                  child: _line(context, previousPassed),
                ),
              if (!isLast)
                Positioned(
                  top: _nodeTop + _nodeSize - _rim,
                  bottom: 0,
                  child: _line(context, passed),
                ),
              Positioned(top: _nodeTop, child: node),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: child,
          ),
        ),
      ],
    ),
  );

  Widget _line(BuildContext context, bool filled) => AnimatedContainer(
    duration: Motion.normal(context),
    width: 2,
    color: filled ? context.colors.success : context.colors.line,
  );
}
