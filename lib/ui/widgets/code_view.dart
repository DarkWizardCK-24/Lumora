import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/code_highlighter.dart';

/// Read-only source code with syntax colours.
class CodeView extends StatelessWidget {
  const CodeView({super.key, required this.code, required this.language});

  final String code;
  final String language;

  static const _background = Color(0xFF262015);

  static Color _color(TokenKind kind) => switch (kind) {
    TokenKind.plain => const Color(0xFFF6EFDF),
    TokenKind.keyword => const Color(0xFFFFC04D),
    TokenKind.string => const Color(0xFF8CE6B8),
    TokenKind.comment => const Color(0xFFA89C83),
    TokenKind.number => const Color(0xFF8FD0FF),
  };

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: _background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(14),
      child: SelectableText.rich(
        TextSpan(
          children: [
            for (final token in highlight(code, language))
              TextSpan(
                text: token.text,
                style: TextStyle(color: _color(token.kind)),
              ),
          ],
        ),
        style: context.text.bodySmall!.copyWith(
          fontFamily: AppTheme.codeFont,
          height: 1.55,
        ),
      ),
    ),
  );
}
