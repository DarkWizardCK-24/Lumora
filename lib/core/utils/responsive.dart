import 'package:material_ui/material_ui.dart';

/// Window sizes the layout responds to.
enum WindowSize {
  /// Phones: bottom bar, one column.
  compact,

  /// Tablets and small windows: icon rail.
  medium,

  /// Laptops and desktops: full sidebar, two columns.
  expanded;

  static WindowSize of(BuildContext context) =>
      switch (MediaQuery.sizeOf(context).width) {
        < 640 => compact,
        < 1100 => medium,
        _ => expanded,
      };
}

extension ResponsiveContext on BuildContext {
  WindowSize get windowSize => WindowSize.of(this);
  bool get isCompact => windowSize == WindowSize.compact;
}
