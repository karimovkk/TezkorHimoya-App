import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_props.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_xml.dart';

/// Uslub xossalari: xatboshi, matn va (jadval uslubida) chegaralar.
typedef DocxStyleProps = ({DocxParaProps para, DocxRunProps run, bool? borders});

/// `word/styles.xml`: hujjat standartlari (`w:docDefaults`) va uslublar —
/// `w:basedOn` zanjiri bo'yicha jamlanadi (asosi avval, keyin ustidagilari).
/// Standart paragraf uslubi ("Normal") — `w:default="1"`. "Heading 1–3" va
/// "Title" uslublari faylda bo'lmasa — Word'dagidek o'rinbosar (qalin, katta).
class DocxStyles {
  DocxStyles._(this.defaultPara, this.defaultRun, this._styles, this._defaultParagraph, this._defaultTable);

  static final empty = DocxStyles._(DocxParaProps.empty, DocxRunProps.empty, const {}, null, null);

  factory DocxStyles.parse(XmlElement? root) {
    if (root == null) return empty;
    final n = DocxNames.of(root);
    final defaults = n.child(root, 'docDefaults');
    final para = DocxParaProps.parse(n.child(n.child(defaults, 'pPrDefault'), 'pPr'), n);
    final run = DocxRunProps.parse(n.child(n.child(defaults, 'rPrDefault'), 'rPr'), n);
    final styles = <String, _Style>{};
    String? defaultParagraph;
    String? defaultTable;
    for (final s in n.children(root, 'style')) {
      final id = n.attr(s, 'styleId');
      if (id == null || id.isEmpty) continue;
      final type = n.attr(s, 'type') ?? 'paragraph';
      final d = n.attr(s, 'default');
      final isDefault = d == '1' || d == 'true' || d == 'on';
      if (isDefault && type == 'paragraph') defaultParagraph ??= id;
      if (isDefault && type == 'table') defaultTable ??= id;
      styles[id] = _Style(
        basedOn: n.val(n.child(s, 'basedOn')),
        para: DocxParaProps.parse(n.child(s, 'pPr'), n),
        run: DocxRunProps.parse(n.child(s, 'rPr'), n),
        borders: _borders(n, n.child(n.child(s, 'tblPr'), 'tblBorders')),
      );
    }
    return DocxStyles._(para, run, styles, defaultParagraph, defaultTable);
  }

  /// Hujjat standartlari (`w:docDefaults`).
  final DocxParaProps defaultPara;
  final DocxRunProps defaultRun;

  final Map<String, _Style> _styles;
  final String? _defaultParagraph;
  final String? _defaultTable;
  final _cache = <String, DocxStyleProps>{};

  /// Paragraf uslubi (null yoki topilmasa — standart paragraf uslubi; faylda
  /// yo'q sarlavha uslubi — standart ustiga o'rinbosar).
  DocxStyleProps paragraph(String? id) {
    if (id != null && _styles.containsKey(id)) return _resolve(id);
    final normal = _defaultParagraph == null ? _none : _resolve(_defaultParagraph);
    final heading = _fallback(id);
    if (heading == null) return normal;
    return (para: normal.para.over(heading.para), run: normal.run.over(heading.run), borders: null);
  }

  static const DocxStyleProps _none = (para: DocxParaProps.empty, run: DocxRunProps.empty, borders: null);

  /// Belgi uslubi (`w:rStyle`).
  DocxRunProps character(String? id) {
    if (id == null || !_styles.containsKey(id)) return DocxRunProps.empty;
    return _resolve(id).run;
  }

  /// Jadval uslubi (`w:tblStyle`; null — standart jadval uslubi).
  DocxStyleProps table(String? id) {
    final key = id != null && _styles.containsKey(id) ? id : _defaultTable;
    return key == null ? _none : _resolve(key);
  }

  DocxStyleProps _resolve(String id) {
    final hit = _cache[id];
    if (hit != null) return hit;
    // Zanjir: o'zi → asosi → … (aylana va juda uzun zanjirdan himoya).
    final chain = <_Style>[];
    final seen = <String>{};
    String? at = id;
    while (at != null && seen.add(at) && chain.length < 24) {
      final s = _styles[at];
      if (s == null) break;
      chain.add(s);
      at = s.basedOn;
    }
    var para = DocxParaProps.empty;
    var run = DocxRunProps.empty;
    bool? borders;
    for (final s in chain.reversed) {
      para = para.over(s.para);
      run = run.over(s.run);
      borders = s.borders ?? borders;
    }
    return _cache[id] = (para: para, run: run, borders: borders);
  }

  /// `styles.xml` da yo'q sarlavha uslublari ("Heading 1–3", "Title") — Word'ning
  /// o'rnatilgani kabi: qalin, kattaroq, keyingi blok bilan bir varaqda. Boshqasi — null.
  DocxStyleProps? _fallback(String? id) {
    final key = (id ?? '').toLowerCase().replaceAll(' ', '');
    final base = _defaultParagraph == null
        ? (defaultRun.halfPoints ?? 20)
        : (_resolve(_defaultParagraph).run.halfPoints ?? defaultRun.halfPoints ?? 20);
    final (double factor, DocAlign? align) = switch (key) {
      'title' => (1.5, DocAlign.center),
      'heading1' => (1.3, null),
      'heading2' => (1.15, null),
      'heading3' => (1.0, null),
      _ => (0.0, null),
    };
    if (factor == 0) return null;
    return (
      para: DocxParaProps(align: align, keepNext: true, before: 240, after: 120),
      run: DocxRunProps(bold: true, halfPoints: (base * factor).roundToDouble()),
      borders: null,
    );
  }

  /// `w:tblBorders`: biror chiziq ko'rinadi — true; hammasi `nil`/`none` — false; yo'q — null.
  static bool? _borders(DocxNames n, XmlElement? e) {
    if (e == null) return null;
    for (final side in e.childElements) {
      final v = n.val(side);
      if (v != null && v != 'nil' && v != 'none') return true;
    }
    return false;
  }

  /// Jadval chegaralari (to'g'ridan-to'g'ri `w:tblBorders`) — [DocxStyles] bilan bir xil qoida.
  static bool? bordersOf(DocxNames n, XmlElement? tblBorders) => _borders(n, tblBorders);
}

class _Style {
  const _Style({required this.basedOn, required this.para, required this.run, required this.borders});

  final String? basedOn;
  final DocxParaProps para;
  final DocxRunProps run;
  final bool? borders;
}
