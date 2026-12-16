import 'package:flutter/material.dart';

/// Minimal Markdown renderer: headings, bullets, bold, inline and fenced code.
class SimpleMarkdown extends StatelessWidget {
  const SimpleMarkdown(this.text, {super.key});
  final String text;

  List<InlineSpan> _inline(String s, TextStyle base) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|(?<!\*)\*[^*\n]+\*(?!\*))');
    var last = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > last) spans.add(TextSpan(text: s.substring(last, m.start), style: base));
      final t = m.group(0)!;
      if (t.startsWith('*') && !t.startsWith('**')) {
        spans.add(TextSpan(text: t.substring(1, t.length - 1), style: base.copyWith(fontStyle: FontStyle.italic)));
      } else if (t.startsWith('**')) {
        spans.add(TextSpan(text: t.substring(2, t.length - 2), style: base.copyWith(fontWeight: FontWeight.w700)));
      } else {
        spans.add(TextSpan(text: t.substring(1, t.length - 1), style: base.copyWith(fontFamily: 'Consolas', backgroundColor: const Color(0x1A64748B))));
      }
      last = m.end;
    }
    if (last < s.length) spans.add(TextSpan(text: s.substring(last), style: base));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium!.copyWith(height: 1.5);
    final out = <Widget>[];
    var inCode = false;
    final code = StringBuffer();
    for (final line in text.split('\n')) {
      if (line.trimLeft().startsWith('```')) {
        if (inCode) {
          out.add(Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(14)),
              child: SelectableText(code.toString().trimRight(), style: const TextStyle(fontFamily: 'Consolas', color: Color(0xFFE2E8F0)))));
          code.clear();
        }
        inCode = !inCode;
        continue;
      }
      if (inCode) {
        code.writeln(line);
      } else if (line.startsWith('### ')) {
        out.add(Padding(padding: const EdgeInsets.only(top: 8), child: Text(line.substring(4), style: base.copyWith(fontSize: 16, fontWeight: FontWeight.w700))));
      } else if (line.startsWith('## ')) {
        out.add(Padding(padding: const EdgeInsets.only(top: 10), child: Text(line.substring(3), style: base.copyWith(fontSize: 19, fontWeight: FontWeight.w700))));
      } else if (line.startsWith('# ')) {
        out.add(Padding(padding: const EdgeInsets.only(top: 12), child: Text(line.substring(2), style: base.copyWith(fontSize: 24, fontWeight: FontWeight.w700))));
      } else if (line.trim() == '---') {
        out.add(const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()));
      } else if (line.startsWith('> ')) {
        out.add(Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            decoration: BoxDecoration(border: Border(left: BorderSide(color: Theme.of(context).colorScheme.primary, width: 3)), color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06)),
            child: Text.rich(TextSpan(children: _inline(line.substring(2), base.copyWith(fontStyle: FontStyle.italic))))));
      } else if (RegExp(r'^\s*- \[[ xX]\] ').hasMatch(line)) {
        final done = RegExp(r'^\s*- \[[xX]\]').hasMatch(line);
        out.add(Padding(
            padding: const EdgeInsets.only(left: 4, top: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, size: 18, color: done ? const Color(0xFF059669) : const Color(0xFF64709A)),
              const SizedBox(width: 8),
              Expanded(child: Text.rich(TextSpan(children: _inline(line.replaceFirst(RegExp(r'^\s*- \[[ xX]\] '), ''), done ? base.copyWith(decoration: TextDecoration.lineThrough, color: const Color(0xFF64709A)) : base)))),
            ])));
      } else if (RegExp(r'^\s*\d+\. ').hasMatch(line)) {
        final m = RegExp(r'^\s*(\d+)\. (.*)').firstMatch(line)!;
        out.add(Padding(
            padding: const EdgeInsets.only(left: 8, top: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text('${m.group(1)}.', style: base.copyWith(fontWeight: FontWeight.w700))),
              Expanded(child: Text.rich(TextSpan(children: _inline(m.group(2)!, base)))),
            ])));
      } else if (line.trimLeft().startsWith('- ') || line.trimLeft().startsWith('* ')) {
        out.add(Padding(
            padding: const EdgeInsets.only(left: 8, top: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('•  '),
              Expanded(child: Text.rich(TextSpan(children: _inline(line.trimLeft().substring(2), base)))),
            ])));
      } else if (line.trim().isEmpty) {
        out.add(const SizedBox(height: 8));
      } else {
        out.add(Text.rich(TextSpan(children: _inline(line, base))));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: out);
  }
}
