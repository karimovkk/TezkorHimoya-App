import 'package:xml/xml.dart';

/// WordprocessingML qismining nomlari. Prefiks qismning ildiz elementidan
/// olinadi (`w:document`, `w:styles` … — odatda `w`); elementlar to'liq nom
/// bilan solishtiriladi (tez: har element uchun satr kesilmaydi).
class DocxNames {
  DocxNames._(this.w, this.mc, this.m);

  /// [root] — qismning ildiz elementi.
  factory DocxNames.of(XmlElement root) {
    String? mc;
    String? m;
    for (final a in root.attributes) {
      if (a.name.prefix != 'xmlns') continue;
      final uri = a.value;
      if (uri == _mcNs) mc = a.name.local;
      if (uri == _mathNs || uri == _mathStrictNs) m = a.name.local;
    }
    return DocxNames._(root.name.prefix, mc ?? 'mc', m ?? 'm');
  }

  static const _mcNs = 'http://schemas.openxmlformats.org/markup-compatibility/2006';
  static const _mathNs = 'http://schemas.openxmlformats.org/officeDocument/2006/math';
  static const _mathStrictNs = 'http://purl.oclc.org/ooxml/officeDocument/math';

  /// WordprocessingML prefiksi (null — prefiksiz, standart nomlar maydoni).
  final String? w;
  final String mc;
  final String m;

  final _names = <String, String>{};

  /// `w:<local>` to'liq nomi (keshlanadi).
  String q(String local) => _names[local] ??= w == null ? local : '$w:$local';

  bool isW(XmlElement e, String local) => e.name.qualified == q(local);

  /// Birinchi `w:<local>` bola element.
  XmlElement? child(XmlElement? e, String local) {
    if (e == null) return null;
    final name = q(local);
    for (final c in e.childElements) {
      if (c.name.qualified == name) return c;
    }
    return null;
  }

  /// `w:<local>` bola elementlar.
  Iterable<XmlElement> children(XmlElement? e, String local) {
    if (e == null) return const [];
    final name = q(local);
    return e.childElements.where((c) => c.name.qualified == name);
  }

  /// `w:<local>` atributi (prefiksiz yozilgani ham).
  String? attr(XmlElement? e, String local) {
    if (e == null) return null;
    return e.getAttribute(q(local)) ?? e.getAttribute(local);
  }

  /// `w:val`.
  String? val(XmlElement? e) => attr(e, 'val');

  /// Yoqish/o'chirish xossasi (`w:b`, `w:i` …): element yo'q — null; `w:val`
  /// yo'q yoki `1/true/on` — true; `0/false/off/none` — false.
  bool? toggle(XmlElement? e) {
    if (e == null) return null;
    final v = val(e)?.trim().toLowerCase();
    if (v == null || v.isEmpty) return true;
    return !(v == '0' || v == 'false' || v == 'off' || v == 'none');
  }

  /// `w:<local>` bola elementning yoqish/o'chirish qiymati.
  bool? flag(XmlElement? e, String local) => toggle(child(e, local));

  bool isMc(XmlElement e, String local) => e.name.qualified == '$mc:$local';

  bool isMath(XmlElement e) => e.name.prefix == m;
}

/// O'lchov (twip, 1/20 pt). Odatda butun son; OOXML ruxsat bergan birliklar
/// ("12pt", "2.5cm", "1in", "10mm", "3pc", "1pi") ham o'qiladi. Noto'g'ri — null.
double? docxTwips(String? raw) {
  if (raw == null) return null;
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return null;
  final m = RegExp(r'^(-?\d+(?:\.\d+)?)(mm|cm|in|pt|pc|pi)?$').firstMatch(s);
  if (m == null) return null;
  final v = double.tryParse(m.group(1)!);
  if (v == null || !v.isFinite) return null;
  return switch (m.group(2)) {
    'mm' => v * 1440 / 25.4,
    'cm' => v * 1440 / 2.54,
    'in' => v * 1440,
    'pt' => v * 20,
    'pc' || 'pi' => v * 240,
    _ => v,
  };
}

/// Twip → mm.
double docxMm(double twips) => twips * 25.4 / 1440;
