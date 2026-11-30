/// Xizmat qoidasi matnini ilovada ko'rsatish uchun xatboshilarga ajratadi
/// (web `RuleBody.tsx` dagi qoida o'rnida — HTML chizilmaydi, faqat matn).
///
/// - Oddiy matn: bo'sh qator bilan ajratilgan xatboshilar.
/// - HTML (`<p>`, `<br>`, `<li>`, `<h3>`, `<blockquote>`, `<b>` ...): bloklar
///   xatboshiga, ro'yxat bandi "• " bilan; skript, uslub va boshqa xavfli
///   bloklar mazmuni bilan tashlanadi, qolgan teglar olib tashlanadi, HTML
///   belgilari (`&amp;`, `&nbsp;`, `&#171;` …) matnga aylanadi. Havolalar —
///   faqat matni (bosilmaydi).
library;

final _anyTag = RegExp(r'</?[a-z][^>]*>', caseSensitive: false);
final _dropped = RegExp(
  r'<(script|style|template|noscript|iframe|object|embed|svg|math|title|head|textarea|select)\b[^>]*>[\s\S]*?</\1\s*>',
  caseSensitive: false,
);
final _lineBreak = RegExp(r'<br\s*/?>', caseSensitive: false);
final _listItem = RegExp(r'<li\b[^>]*>', caseSensitive: false);
final _blockEdge = RegExp(
  r'</?(p|div|h[1-6]|ul|ol|li|blockquote|section|article|table|tr)\b[^>]*>',
  caseSensitive: false,
);
final _tag = RegExp(r'<[^>]*>');
final _paragraphGap = RegExp(r'\n[ \t]*\n');
final _spaces = RegExp('[ \t\u00a0]+');
final _entity = RegExp(r'&(#x[0-9a-f]+|#\d+|[a-z]+);', caseSensitive: false);

const _named = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'laquo': '«',
  'raquo': '»',
  'mdash': '—',
  'ndash': '–',
  'hellip': '…',
  'lsquo': '‘',
  'rsquo': '’',
  'ldquo': '“',
  'rdquo': '”',
  'bull': '•',
  'middot': '·',
  'shy': '',
};

String _decode(String s) => s.replaceAllMapped(_entity, (m) {
  final body = m.group(1)!;
  if (body.startsWith('#')) {
    final hex = body.length > 1 && (body[1] == 'x' || body[1] == 'X');
    final code = int.tryParse(hex ? body.substring(2) : body.substring(1), radix: hex ? 16 : 10);
    if (code == null || code <= 0 || code > 0x10FFFF) return m.group(0)!;
    return String.fromCharCode(code);
  }
  return _named[body.toLowerCase()] ?? m.group(0)!;
});

/// Qoida matnining xatboshilari (bo'sh — matn yo'q).
List<String> ruleParagraphs(String body) {
  var s = body.replaceAll('\r\n', '\n').trim();
  if (s.isEmpty) return const [];
  if (_anyTag.hasMatch(s)) {
    s = s
        .replaceAll(_dropped, '')
        .replaceAll(_lineBreak, '\n')
        .replaceAll(_listItem, '\n\n• ')
        .replaceAll(_blockEdge, '\n\n')
        .replaceAll(_tag, '');
    s = _decode(s);
  }
  return s
      .split(_paragraphGap)
      .map(
        (p) => p
            .split('\n')
            .map((line) => line.replaceAll(_spaces, ' ').trim())
            .where((line) => line.isNotEmpty)
            .join('\n'),
      )
      .where((p) => p.isNotEmpty && p != '•')
      .toList();
}
