import 'package:flutter/material.dart';
import '../../core/colors/app_colors.dart';

/// One muted line for a section that has nothing in it.
class EmptyInline extends StatelessWidget {
  const EmptyInline({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(color: Palette.muted));
}
