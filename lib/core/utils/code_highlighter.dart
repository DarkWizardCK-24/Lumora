enum TokenKind { plain, keyword, string, comment, number }

typedef CodeToken = ({String text, TokenKind kind});

const codeLanguages = [
  'Python',
  'Dart',
  'Java',
  'JavaScript',
  'C++',
  'C',
  'Kotlin',
  'Swift',
  'Go',
  'SQL',
  'Text',
];

const _extensions = {
  'py': 'Python',
  'dart': 'Dart',
  'java': 'Java',
  'js': 'JavaScript',
  'ts': 'JavaScript',
  'cpp': 'C++',
  'cc': 'C++',
  'h': 'C++',
  'c': 'C',
  'kt': 'Kotlin',
  'swift': 'Swift',
  'go': 'Go',
  'sql': 'SQL',
};

/// The language of a source file, or null when it is not a known one.
String? languageOfFile(String name) =>
    _extensions[name.split('.').last.toLowerCase()];

/// The usual file ending of [language].
String extensionOf(String language) =>
    _extensions.entries.where((e) => e.value == language).firstOrNull?.key ??
    'txt';

const _keywords = {
  // Shared by most languages.
  'if', 'else', 'for', 'while', 'do', 'return', 'break', 'continue', 'class',
  'switch', 'case', 'default', 'try', 'catch', 'finally', 'throw', 'new',
  'import', 'in', 'is', 'as', 'void', 'int', 'double', 'float', 'bool', 'char',
  'true', 'false', 'null', 'this', 'super', 'static', 'const', 'final', 'var',
  'enum', 'extends', 'implements', 'abstract', 'public', 'private',
  'protected', 'async', 'await', 'yield', 'interface', 'package',
  // Python.
  'def', 'elif', 'lambda', 'None', 'True', 'False', 'and', 'or', 'not', 'from',
  'pass', 'raise', 'except', 'with', 'self', 'global', 'del', 'assert',
  // JavaScript, Kotlin, Swift, Go, C++.
  'function', 'let', 'typeof', 'undefined', 'export', 'fun', 'val', 'when',
  'func', 'guard', 'struct', 'nil', 'defer', 'go', 'chan', 'range', 'type',
  'using', 'namespace', 'template', 'auto', 'include', 'String', 'late',
  'required', 'unsigned', 'long', 'short', 'sizeof',
};

const _sqlKeywords = {
  'select', 'from', 'where', 'insert', 'into', 'values', 'update', 'set', //
  'delete', 'create', 'table', 'join', 'left', 'right', 'inner', 'outer', 'on',
  'group', 'by', 'order', 'having', 'limit', 'as', 'and', 'or', 'not', 'null',
  'distinct', 'union', 'case', 'when', 'then', 'else', 'end', 'in', 'is',
  'primary', 'key', 'foreign', 'references', 'index', 'drop', 'alter', 'with',
};

final _hashComments = _pattern('#[^\n]*');
final _dashComments = _pattern('--[^\n]*');
final _slashComments = _pattern(r'//[^\n]*|/\*[\s\S]*?(?:\*/|$)');

RegExp _pattern(String comment) => RegExp(
  '(?<comment>$comment)'
  r'''|(?<string>"""[\s\S]*?(?:"""|$)|'''
  r"""'''[\s\S]*?(?:'''|$)|"(?:\\.|[^"\\\n])*"?|'(?:\\.|[^'\\\n])*'?|`[^`]*`?)"""
  r'|(?<number>\b\d[\w.]*)'
  r'|(?<word>[A-Za-z_]\w*)',
);

/// Splits [code] into coloured parts. The parts always join back to [code].
List<CodeToken> highlight(String code, String language) {
  if (language == 'Text') return [(text: code, kind: TokenKind.plain)];
  final isSql = language == 'SQL';
  final pattern = switch (language) {
    'Python' => _hashComments,
    'SQL' => _dashComments,
    _ => _slashComments,
  };
  final tokens = <CodeToken>[];
  var end = 0;
  for (final match in pattern.allMatches(code)) {
    if (match.start > end) {
      tokens.add((
        text: code.substring(end, match.start),
        kind: TokenKind.plain,
      ));
    }
    tokens.add((text: match[0]!, kind: _kindOf(match, isSql)));
    end = match.end;
  }
  if (end < code.length) {
    tokens.add((text: code.substring(end), kind: TokenKind.plain));
  }
  return tokens;
}

TokenKind _kindOf(RegExpMatch match, bool isSql) {
  if (match.namedGroup('comment') != null) return TokenKind.comment;
  if (match.namedGroup('string') != null) return TokenKind.string;
  if (match.namedGroup('number') != null) return TokenKind.number;
  final word = match.namedGroup('word')!;
  final known = isSql
      ? _sqlKeywords.contains(word.toLowerCase())
      : _keywords.contains(word);
  return known ? TokenKind.keyword : TokenKind.plain;
}
