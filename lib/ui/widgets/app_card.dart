import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart';

/// The standard surface. With [onTap] it lifts on hover and dips on press.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lifted = _hover && widget.onTap != null;
    final radius = BorderRadius.circular(AppTheme.radius);
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: Motion.quick(context),
      child: AnimatedContainer(
        duration: Motion.quick(context),
        decoration: BoxDecoration(
          color: widget.color ?? c.surface,
          borderRadius: radius,
          border: Border.all(
            color: lifted
                ? context.accent.withValues(alpha: 0.5)
                : widget.borderColor ?? c.line,
          ),
          boxShadow: [
            if (lifted)
              BoxShadow(
                color: context.accent.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: widget.onTap == null
              ? Padding(padding: widget.padding, child: widget.child)
              : InkWell(
                  borderRadius: radius,
                  onTap: widget.onTap,
                  onHover: (v) => setState(() => _hover = v),
                  onHighlightChanged: (v) => setState(() => _pressed = v),
                  child: Padding(padding: widget.padding, child: widget.child),
                ),
        ),
      ),
    );
  }
}
