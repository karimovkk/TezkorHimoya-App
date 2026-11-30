/// Manba sarlavhasi qismlari: "Mehnat kodeksi, 161-modda. Ishdan bo'shatish" →
/// hujjat, modda, sarlavha (`law/lib/agentAnswer.ts` `splitSourceTitle`).
class SourceTitle {
  const SourceTitle({required this.doc, required this.article, required this.heading});

  final String doc;
  final String article;
  final String heading;

  static final _re = RegExp(r'^(.*?),\s*(\d[^,.]*?modda(?:si)?)\.?\s*(.*)$', caseSensitive: false);

  factory SourceTitle.parse(String title) {
    final t = title.trim();
    final m = _re.firstMatch(t);
    if (m == null) return SourceTitle(doc: t, article: '', heading: '');
    return SourceTitle(doc: m.group(1)!.trim(), article: m.group(2)!.trim(), heading: m.group(3)!.trim());
  }
}

/// Manba havolasini solishtirish uchun: oxiridagi `/` olib tashlanadi.
String normSourceUrl(String url) => url.trim().replaceFirst(RegExp(r'/+(?=#|$)'), '');
