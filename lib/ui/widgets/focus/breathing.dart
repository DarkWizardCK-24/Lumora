import 'package:flutter/material.dart';

/// Gently scales its child in and out, like a breathing guide. Static when disabled.
class Breathing extends StatefulWidget {
  const Breathing({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;
  @override
  State<Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<Breathing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant Breathing old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.enabled && _c.isAnimating) {
      _c.animateTo(0, duration: const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.scale(scale: 1 + 0.04 * Curves.easeInOut.transform(_c.value), child: child),
      child: widget.child);
}
