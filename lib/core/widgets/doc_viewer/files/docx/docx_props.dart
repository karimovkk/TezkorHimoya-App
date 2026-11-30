import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_xml.dart';

/// Tabulyatsiya to'xtashi turi (`w:tab w:val`).
enum DocxTabKind { left, center, right, decimal, bar, clear }

/// Tabulyatsiya to'xtashi: joyi chap hoshiyadan (twip), turi va to'ldiruvchisi
/// (`dot`, `hyphen`, `underscore` …; null — yo'q).
class DocxTabStop {
  const DocxTabStop(this.pos, this.kind, [this.leader]);

  final double pos;
  final DocxTabKind kind;
  final String? leader;

  static DocxTabStop? parse(XmlElement e, DocxNames n) {
    final pos = docxTwips(n.attr(e, 'pos'));
    if (pos == null) return null;
    final kind = switch (n.val(e)) {
      'center' => DocxTabKind.center,
      'right' || 'end' => DocxTabKind.right,
      'decimal' => DocxTabKind.decimal,
      'bar' => DocxTabKind.bar,
      'clear' => DocxTabKind.clear,
      _ => DocxTabKind.left,
    };
    final leader = n.attr(e, 'leader');
    return DocxTabStop(pos, kind, leader == null || leader == 'none' ? null : leader);
  }
}

/// Xatboshi xossalari (`w:pPr`) — null: shu darajada berilmagan (yuqoridagisi
/// qoladi). O'lchamlar twip'da; [first] manfiy — osilgan chekinish.
class DocxParaProps {
  const DocxParaProps({
    this.styleId,
    this.align,
    this.left,
    this.right,
    this.first,
    this.before,
    this.after,
    this.beforeAuto,
    this.afterAuto,
    this.line,
    this.lineRule,
    this.keepNext,
    this.pageBreakBefore,
    this.contextual,
    this.numId,
    this.ilvl,
    this.tabs,
    this.sectionBreak = false,
  });

  static const empty = DocxParaProps();

  final String? styleId;
  final DocAlign? align;
  final double? left;
  final double? right;
  final double? first;
  final double? before;
  final double? after;
  final bool? beforeAuto;
  final bool? afterAuto;
  final double? line;
  final String? lineRule;
  final bool? keepNext;
  final bool? pageBreakBefore;
  final bool? contextual;

  /// Ro'yxat (`w:numPr`): `numId` "0" — ro'yxat emas (meros bekor qilinadi).
  final String? numId;
  final int? ilvl;

  /// Shu darajadagi to'xtashlar (`clear` — merosdagini olib tashlaydi).
  final List<DocxTabStop>? tabs;

  /// Bo'lim shu xatboshida tugaydi (`w:pPr/w:sectPr`, uzluksiz emas) — keyingisi yangi varaqdan.
  final bool sectionBreak;

  /// [o] ustun turadi (berilgan qiymatlari bilan).
  DocxParaProps over(DocxParaProps o) => DocxParaProps(
    styleId: o.styleId ?? styleId,
    align: o.align ?? align,
    left: o.left ?? left,
    right: o.right ?? right,
    first: o.first ?? first,
    before: o.before ?? before,
    after: o.after ?? after,
    beforeAuto: o.beforeAuto ?? beforeAuto,
    afterAuto: o.afterAuto ?? afterAuto,
    line: o.line ?? line,
    lineRule: o.line != null ? o.lineRule : (o.lineRule ?? lineRule),
    keepNext: o.keepNext ?? keepNext,
    pageBreakBefore: o.pageBreakBefore ?? pageBreakBefore,
    contextual: o.contextual ?? contextual,
    numId: o.numId ?? numId,
    ilvl: o.numId != null ? o.ilvl : (o.ilvl ?? ilvl),
    tabs: _mergeTabs(tabs, o.tabs),
    sectionBreak: o.sectionBreak,
  );

  static List<DocxTabStop>? _mergeTabs(List<DocxTabStop>? base, List<DocxTabStop>? over) {
    if (over == null) return base;
    final out = [...?base];
    for (final t in over) {
      out.removeWhere((b) => (b.pos - t.pos).abs() < 1);
      if (t.kind != DocxTabKind.clear) out.add(t);
    }
    out.sort((a, b) => a.pos.compareTo(b.pos));
    return out;
  }

  static DocxParaProps parse(XmlElement? pPr, DocxNames n) {
    if (pPr == null) return empty;
    final ind = n.child(pPr, 'ind');
    final spacing = n.child(pPr, 'spacing');
    final numPr = n.child(pPr, 'numPr');
    final tabs = n.child(pPr, 'tabs');
    final sect = n.child(pPr, 'sectPr');
    // Osilgan chekinish birinchi qator chekinishidan ustun (OOXML qoidasi).
    final hanging = docxTwips(n.attr(ind, 'hanging'));
    // `first-line` — eski yozuv (Apple TextEdit/Pages eksporti ham shunday yozadi).
    final firstLine = docxTwips(n.attr(ind, 'firstLine') ?? n.attr(ind, 'first-line'));
    return DocxParaProps(
      styleId: n.val(n.child(pPr, 'pStyle')),
      align: _align(n.val(n.child(pPr, 'jc'))),
      left: docxTwips(n.attr(ind, 'left') ?? n.attr(ind, 'start')),
      right: docxTwips(n.attr(ind, 'right') ?? n.attr(ind, 'end')),
      first: hanging != null ? -hanging : firstLine,
      before: docxTwips(n.attr(spacing, 'before')),
      after: docxTwips(n.attr(spacing, 'after')),
      beforeAuto: _onOff(n.attr(spacing, 'beforeAutospacing')),
      afterAuto: _onOff(n.attr(spacing, 'afterAutospacing')),
      line: docxTwips(n.attr(spacing, 'line')),
      lineRule: n.attr(spacing, 'lineRule'),
      keepNext: n.flag(pPr, 'keepNext'),
      pageBreakBefore: n.flag(pPr, 'pageBreakBefore'),
      contextual: n.flag(pPr, 'contextualSpacing'),
      numId: n.val(n.child(numPr, 'numId')),
      ilvl: int.tryParse(n.val(n.child(numPr, 'ilvl')) ?? ''),
      tabs: tabs == null ? null : [for (final t in n.children(tabs, 'tab')) ?DocxTabStop.parse(t, n)],
      sectionBreak: sect != null && n.val(n.child(sect, 'type')) != 'continuous',
    );
  }

  static bool? _onOff(String? v) {
    if (v == null) return null;
    final s = v.trim().toLowerCase();
    return s == '1' || s == 'true' || s == 'on';
  }

  static DocAlign? _align(String? v) => switch (v) {
    'left' || 'start' => DocAlign.start,
    'center' => DocAlign.center,
    'right' || 'end' => DocAlign.end,
    'both' ||
    'distribute' ||
    'justify' ||
    'thaiDistribute' ||
    'lowKashida' ||
    'mediumKashida' ||
    'highKashida' => DocAlign.justify,
    _ => null,
  };
}

/// Matn bo'lagi xossalari (`w:rPr`).
class DocxRunProps {
  const DocxRunProps({
    this.styleId,
    this.bold,
    this.italic,
    this.underline,
    this.caps,
    this.smallCaps,
    this.vanish,
    this.halfPoints,
    this.vertAlign,
    this.font,
  });

  static const empty = DocxRunProps();

  final String? styleId;
  final bool? bold;
  final bool? italic;
  final bool? underline;
  final bool? caps;
  final bool? smallCaps;

  /// Yashirin matn (`w:vanish`) — ko'rsatilmaydi.
  final bool? vanish;

  /// Shrift o'lchami, yarim punktlarda (`w:sz`).
  final double? halfPoints;

  /// `superscript` / `subscript`.
  final String? vertAlign;

  /// Shrift nomi (`w:rFonts w:ascii`) — faqat belgili shriftlar (Symbol, Wingdings) uchun.
  final String? font;

  DocxRunProps over(DocxRunProps o) => DocxRunProps(
    styleId: o.styleId ?? styleId,
    bold: o.bold ?? bold,
    italic: o.italic ?? italic,
    underline: o.underline ?? underline,
    caps: o.caps ?? caps,
    smallCaps: o.smallCaps ?? smallCaps,
    vanish: o.vanish ?? vanish,
    halfPoints: o.halfPoints ?? halfPoints,
    vertAlign: o.vertAlign ?? vertAlign,
    font: o.font ?? font,
  );

  static DocxRunProps parse(XmlElement? rPr, DocxNames n) {
    if (rPr == null) return empty;
    final u = n.child(rPr, 'u');
    final fonts = n.child(rPr, 'rFonts');
    return DocxRunProps(
      styleId: n.val(n.child(rPr, 'rStyle')),
      bold: n.flag(rPr, 'b'),
      italic: n.flag(rPr, 'i'),
      underline: u == null ? null : n.val(u) != 'none',
      caps: n.flag(rPr, 'caps'),
      smallCaps: n.flag(rPr, 'smallCaps'),
      vanish: n.flag(rPr, 'vanish') ?? n.flag(rPr, 'webHidden'),
      halfPoints: double.tryParse(n.val(n.child(rPr, 'sz')) ?? ''),
      vertAlign: n.val(n.child(rPr, 'vertAlign')),
      font: n.attr(fonts, 'ascii') ?? n.attr(fonts, 'hAnsi'),
    );
  }
}
