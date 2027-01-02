import 'package:material_ui/material_ui.dart';

/// Animation timings. All of them collapse to zero when the device asks for
/// reduced motion.
abstract final class Motion {
  static const curve = Curves.easeOutCubic;
  static const _quick = Duration(milliseconds: 160);
  static const _normal = Duration(milliseconds: 280);
  static const _slow = Duration(milliseconds: 800);

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration quick(BuildContext c) => reduced(c) ? Duration.zero : _quick;
  static Duration normal(BuildContext c) =>
      reduced(c) ? Duration.zero : _normal;
  static Duration slow(BuildContext c) => reduced(c) ? Duration.zero : _slow;
}
