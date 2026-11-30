/// Ro'yxat bandining bir qismi: oddiy matn yoki «iqtibos».
class MdItemPart {
  const MdItemPart(this.text, {this.quote = false});

  final String text;
  final bool quote;
}

/// Ro'yxat bandi: qismlar (matn va iqtiboslar) va ichki ro'yxat.
class MdItem {
  MdItem(this.parts, this.sub);

  final List<MdItemPart> parts;
  final List<String> sub;

  /// Bandning butun matni (qismlar bo'sh joy bilan).
  String get plain => parts.map((p) => p.text).join(' ').trim();
}
