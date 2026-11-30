import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_body.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_numbering.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_package.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_styles.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_xml.dart';

/// O'qilgan Word hujjati: bloklar va varaq o'lchami (birinchi bo'limniki).
class DocxDocument {
  const DocxDocument(this.blocks, this.spec);

  final List<DocBlock> blocks;
  final DocPageSpec spec;
}

/// Word (DOCX) o'quvchisi (2026-11-20): `word/document.xml` (xatboshilar,
/// matn bo'laklari, jadvallar, varaq bo'linishlari), `word/styles.xml`
/// (standartlar va uslublar, `w:basedOn` zanjiri), `word/numbering.xml`
/// (ro'yxat belgilari), `word/settings.xml` (standart tab oralig'i) va
/// `w:sectPr` (varaq o'lchami va hoshiyalari, twip → mm).
///
/// Shrift doim PT Serif (`DocPalette.serif`): Times New Roman ilovaga
/// qo'shilmagan (litsenziya) — tuzilish, tekislash, chekinish, oraliqlar,
/// qalin/kursiv/tagi chizilgan va o'lchamlar asl hujjatdagidek.
/// Rasmlar, kolontitullar va izohlar ko'rsatilmaydi.
///
/// Ochib bo'lmasa — [DocFileException] (eski `.doc`, parol bilan himoyalangan,
/// buzilgan yoki juda katta fayl).
abstract final class DocxReader {
  /// Shu oqimda o'qiydi (testlar va kichik fayllar).
  static DocxDocument read(Uint8List bytes) {
    try {
      return _read(bytes);
    } on DocFileException {
      rethrow;
    } catch (_) {
      // Kutilmagan tuzilish — fayl buzilgan deb hisoblanadi (ilova yiqilmaydi).
      throw DocFileException(DocFileProblem.damaged);
    }
  }

  /// Alohida isolate'da o'qiydi — katta hujjat sahifa animatsiyasini to'xtatmaydi.
  static Future<DocxDocument> readInBackground(Uint8List bytes) async {
    try {
      return await Isolate.run(() => read(bytes), debugName: 'docx');
    } on DocFileException {
      rethrow;
    } catch (_) {
      throw DocFileException(DocFileProblem.damaged);
    }
  }

  static DocxDocument _read(Uint8List bytes) {
    final pkg = DocxPackage.decode(bytes);
    final main = pkg.mainPath;
    final root = pkg.part(main, maxBytes: DocxPackage.maxDocumentBytes);
    if (root == null) throw DocFileException(DocFileProblem.damaged);
    final n = DocxNames.of(root);
    final body = n.child(root, 'body');
    if (body == null) throw DocFileException(DocFileProblem.damaged);
    final styles = DocxStyles.parse(pkg.related(main, 'styles'));
    final numbering = DocxNumbering.parse(pkg.related(main, 'numbering'));
    final settings = pkg.related(main, 'settings');
    double? tab;
    if (settings != null) {
      final sn = DocxNames.of(settings);
      tab = docxTwips(sn.val(sn.child(settings, 'defaultTabStop')));
    }
    final spec = _spec(n, body, styles);
    final blocks = DocxBody(
      n: n,
      styles: styles,
      numbering: numbering,
      spec: spec,
      defaultTab: tab != null && tab >= 36 ? tab : 720,
    ).read(body);
    return DocxDocument(blocks, spec);
  }

  /// Birinchi bo'lim (`w:pPr/w:sectPr`, bo'lmasa `w:body/w:sectPr`) varag'i;
  /// asosiy shrift va qator oralig'i — standart paragraf uslubidan ("Normal").
  static DocPageSpec _spec(DocxNames n, XmlElement body, DocxStyles styles) {
    const a4 = DocPageSpec.a4;
    final sect = _firstSection(n, body);
    final size = n.child(sect, 'pgSz');
    final margins = n.child(sect, 'pgMar');
    double mm(String? raw, double fallback) {
      final t = docxTwips(raw);
      return t == null ? fallback : docxMm(t).abs();
    }

    var width = mm(n.attr(size, 'w'), a4.widthMm).clamp(50.0, 1200.0);
    var height = mm(n.attr(size, 'h'), a4.heightMm).clamp(50.0, 1200.0);
    if (n.attr(size, 'orient') == 'landscape' && width < height) (width, height) = (height, width);
    var left =
        mm(n.attr(margins, 'left') ?? n.attr(margins, 'start'), a4.marginLeftMm) + mm(n.attr(margins, 'gutter'), 0);
    var right = mm(n.attr(margins, 'right') ?? n.attr(margins, 'end'), a4.marginRightMm);
    var top = mm(n.attr(margins, 'top'), a4.marginTopMm);
    var bottom = mm(n.attr(margins, 'bottom'), a4.marginBottomMm);
    // Matn uchun joy qolsin (noto'g'ri hoshiyalar): eni va bo'yining kamida 40 %i.
    if (left + right > width * 0.6) {
      final k = width * 0.6 / (left + right);
      left *= k;
      right *= k;
    }
    if (top + bottom > height * 0.6) {
      final k = height * 0.6 / (top + bottom);
      top *= k;
      bottom *= k;
    }
    final normal = styles.paragraph(null);
    // Uslublarda o'lcham yo'q (masalan, styles.xml siz fayl) — matnning eng ko'p
    // uchraydigan o'lchami (aks holda Word standarti — 10 pt).
    final half = styles.defaultRun.over(normal.run).halfPoints ?? _commonSize(n, body) ?? 20;
    final base = (half / 2).clamp(6.0, 48.0);
    final line = docxLineHeight(styles.defaultPara.over(normal.para), base) ?? docxSingleLine;
    return DocPageSpec(
      widthMm: _round(width),
      heightMm: _round(height),
      marginLeftMm: _round(left),
      marginRightMm: _round(right),
      marginTopMm: _round(top),
      marginBottomMm: _round(bottom),
      baseFontPt: base,
      lineHeight: math.max(0.8, line),
    );
  }

  static double _round(double v) => (v * 100).roundToDouble() / 100;

  /// Matn bo'laklaridagi `w:sz` (yarim punkt) — eng ko'p matn shu o'lchamda.
  static double? _commonSize(DocxNames n, XmlElement body) {
    final run = n.q('r');
    final text = n.q('t');
    final chars = <double, int>{};
    for (final r in body.descendants.whereType<XmlElement>()) {
      if (r.name.qualified != run) continue;
      final size = double.tryParse(n.val(n.child(n.child(r, 'rPr'), 'sz')) ?? '');
      if (size == null || size <= 0) continue;
      var count = 0;
      for (final t in r.childElements) {
        if (t.name.qualified == text) count += t.innerText.length;
      }
      if (count > 0) chars[size] = (chars[size] ?? 0) + count;
    }
    if (chars.isEmpty) return null;
    return chars.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  static XmlElement? _firstSection(DocxNames n, XmlElement body) {
    for (final e in body.childElements) {
      if (n.isW(e, 'p')) {
        final s = n.child(n.child(e, 'pPr'), 'sectPr');
        if (s != null) return s;
      } else if (n.isW(e, 'sdt')) {
        for (final p in n.children(n.child(e, 'sdtContent'), 'p')) {
          final s = n.child(n.child(p, 'pPr'), 'sectPr');
          if (s != null) return s;
        }
      }
    }
    return n.child(body, 'sectPr');
  }
}
