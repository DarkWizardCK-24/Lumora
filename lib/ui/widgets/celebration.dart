import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';

/// Throws a short burst of confetti over the whole app.
void celebrate(BuildContext context) {
  if (Motion.reduced(context)) return;
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _Confetti(onDone: () => entry.remove()));
  overlay.insert(entry);
}

class _Confetti extends StatefulWidget {
  const _Confetti({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1400),
        )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.onDone();
        })
        ..forward();

  final _pieces = List.generate(56, (_) => _Piece(Random()));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _ConfettiPainter(_controller, _pieces),
    ),
  );
}

class _Piece {
  _Piece(Random r)
    : angle = -pi / 2 + (r.nextDouble() - 0.5) * pi * 1.1,
      speed = 320 + r.nextDouble() * 520,
      spin = (r.nextDouble() - 0.5) * 14,
      size = 5 + r.nextDouble() * 5,
      color = labelColors[r.nextInt(labelColors.length)];

  final double angle, speed, spin, size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.pieces) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 1.4;
    final origin = Offset(size.width / 2, size.height * 0.45);
    for (final p in pieces) {
      canvas
        ..save()
        ..translate(
          origin.dx + cos(p.angle) * p.speed * t,
          origin.dy + sin(p.angle) * p.speed * t + 620 * t * t,
        )
        ..rotate(p.spin * t)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 1.6,
            ),
            const Radius.circular(2),
          ),
          Paint()
            ..color = p.color.withValues(
              alpha: (1 - animation.value).clamp(0.0, 1.0),
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
