/// Qator ichidagi bo'lak turi.
enum MdInlineType { text, bold, italic, code, link }

/// AI javobidagi qator ichi bo'lagi: oddiy matn, **qalin**, *kursiv*,
/// `kod` yoki [havola](https://...).
///
/// Web manbasi: `law/components/chat/AgentAnswer.tsx` (`INLINE_RE`, `inline`).
/// HTML ishlatilmaydi — natija faqat matn bo'laklari.
class MdInline {
  const MdInline.text(this.text)
      : type = MdInlineType.text,
        url = '',
        children = const [];

  const MdInline.code(this.text)
      : type = MdInlineType.code,
        url = '',
        children = const [];

  const MdInline.bold(this.children)
      : type = MdInlineType.bold,
        text = '',
        url = '';

  const MdInline.italic(this.children)
      : type = MdInlineType.italic,
        text = '',
        url = '';

  const MdInline.link(this.url, this.children)
      : type = MdInlineType.link,
        text = '';

  final MdInlineType type;

  /// `text` va `code` uchun.
  final String text;

  /// Faqat `link` uchun (http(s) yoki mailto).
  final String url;

  /// `bold`, `italic`, `link` ichidagi bo'laklar.
  final List<MdInline> children;

  /// Bo'lakning sof matni.
  String get plain => type == MdInlineType.text || type == MdInlineType.code
      ? text
      : children.map((c) => c.plain).join();
}

// Havola, **qalin**, `kod`, *kursiv*, _kursiv_. Kursiv shakllari oldingi
// belgini ushlaydi: snake_case yoki 2*3*4 kursivga aylanmaydi.
final _inlineRe = RegExp(
  r'\[([^\]]+)\]\(([^)\s]+)\)|\*\*([^*]+?)\*\*|`([^`]+)`|(^|[^\w*])\*([^*\s][^*]*?)\*(?![\w*])|(^|[^\w_])_([^_\s][^_]*?)_(?![\w_])',
);
final _safeUrl = RegExp(r'^(https?://|mailto:)', caseSensitive: false);

/// Matnni qator ichi bo'laklariga ajratadi. Xavfsiz bo'lmagan havola oddiy
/// matn bo'lib qoladi.
List<MdInline> parseInline(String text) {
  final out = <MdInline>[];
  var last = 0;
  for (final m in _inlineRe.allMatches(text)) {
    final pre = m.group(5) ?? m.group(7) ?? '';
    final at = m.start + pre.length;
    if (at > last) out.add(MdInline.text(text.substring(last, at)));
    if (m.group(1) != null) {
      final label = parseInline(m.group(1)!);
      final url = m.group(2)!;
      if (_safeUrl.hasMatch(url)) {
        out.add(MdInline.link(url, label));
      } else {
        out.addAll(label);
      }
    } else if (m.group(3) != null) {
      out.add(MdInline.bold(parseInline(m.group(3)!)));
    } else if (m.group(4) != null) {
      out.add(MdInline.code(m.group(4)!));
    } else {
      out.add(MdInline.italic(parseInline(m.group(6) ?? m.group(8) ?? '')));
    }
    last = m.end;
  }
  if (last < text.length) out.add(MdInline.text(text.substring(last)));
  return out;
}
