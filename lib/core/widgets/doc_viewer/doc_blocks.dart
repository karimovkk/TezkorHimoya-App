// Hujjat ko'ruvchisining modeli (2026-11-20): hujjat — bloklar ketma-ketligi
// (xatboshi, jadval, varaq bo'linishi) va varaq o'lchami. Manbalari:
// - backend'ning oddiy matni (`POST …/render`, `…/preview`) — `parseDocText`;
// - DOCX (`word/document.xml`) — boshqa o'quvchi shu bloklarni yasaydi.
// Bloklar `DocLayout` bilan A4 varaqlarga bo'linadi va "O'qish" rejimida
// telefon eniga qayta oqiziladi.
import 'package:flutter/foundation.dart';

/// Xatboshi ichidagi matn bo'lagi (DOCX'dagi `w:r`).
@immutable
class DocRun {
  const DocRun(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.placeholder = false,
    this.sizeFactor = 1,
  });

  /// To'ldiriladigan joy: [text] — yorlig'i, qavssiz ("Sud nomi").
  const DocRun.placeholder(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.sizeFactor = 1,
  }) : placeholder = true;

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;

  /// To'ldiriladigan joy (`{Sud nomi}`, `{{court_name}}`): varaqda yumshoq
  /// ko'k "chip" bo'lib chiziladi, qavslar ko'rinmaydi.
  final bool placeholder;

  /// Shrift o'lchami — varaqning asosiy o'lchamiga ([DocPageSpec.baseFontPt])
  /// nisbatan: 1 — asosiy, 1.2 — 20 % katta (DOCX `w:sz` / asosiy o'lcham).
  final double sizeFactor;

  @override
  bool operator ==(Object other) =>
      other is DocRun &&
      other.text == text &&
      other.bold == bold &&
      other.italic == italic &&
      other.underline == underline &&
      other.placeholder == placeholder &&
      other.sizeFactor == sizeFactor;

  @override
  int get hashCode => Object.hash(text, bold, italic, underline, placeholder, sizeFactor);

  @override
  String toString() => placeholder ? 'DocRun.placeholder($text)' : 'DocRun($text)';
}

/// Xatboshi tekislanishi (DOCX `w:jc`: left/start, center, right/end, both).
enum DocAlign { start, center, end, justify }

/// Hujjat bloki: [DocParagraph], [DocTable] yoki [DocPageBreak].
@immutable
sealed class DocBlock {
  const DocBlock();
}

/// Xatboshi (DOCX `w:p`). O'lchamlar hujjat birliklarida: chekinishlar — mm,
/// oraliqlar — pt (DOCX twip'lari: mm = twip / 56.7, pt = twip / 20).
final class DocParagraph extends DocBlock {
  const DocParagraph(
    this.runs, {
    this.align = DocAlign.start,
    this.firstLineIndentMm = 0,
    this.leftIndentMm = 0,
    this.rightIndentMm = 0,
    this.spaceBeforePt = 0,
    this.spaceAfterPt = 0,
    this.lineHeight,
    this.keepWithNext = false,
    this.pageBreakBefore = false,
    this.listMarker,
  });

  final List<DocRun> runs;
  final DocAlign align;

  /// Birinchi qator chekinishi (ish yuritishda 12,5 mm). Manfiy (osilgan)
  /// chekinish [listMarker] bilan ishlaydi: belgi chap chekinish oldida turadi;
  /// belgisiz — e'tiborga olinmaydi (hamma qatorlar [leftIndentMm] dan).
  final double firstLineIndentMm;
  final double leftIndentMm;
  final double rightIndentMm;

  /// Xatboshi oldidagi va keyingi bo'shliq. Varaq boshida "oldingi" bo'shliq
  /// tashlanadi (Word kabi).
  final double spaceBeforePt;
  final double spaceAfterPt;

  /// Qator oralig'i (shrift o'lchamiga ko'paytuvchi); null — [DocPageSpec.lineHeight].
  final double? lineHeight;

  /// Keyingi blok bilan bir varaqda (sarlavhalar): varaq oxirida yolg'iz
  /// qolmaydi; bunday xatboshi varaqlarga bo'linmaydi.
  final bool keepWithNext;

  /// Doim yangi varaqdan boshlanadi.
  final bool pageBreakBefore;

  /// Ro'yxat belgisi ("1.", "•", "а)") — chap chekinish oldida, osilib turadi.
  final String? listMarker;

  /// Xatboshining oddiy matni (yorliqlar — qavssiz).
  String get text => runs.map((r) => r.text).join();

  @override
  bool operator ==(Object other) =>
      other is DocParagraph &&
      listEquals(other.runs, runs) &&
      other.align == align &&
      other.firstLineIndentMm == firstLineIndentMm &&
      other.leftIndentMm == leftIndentMm &&
      other.rightIndentMm == rightIndentMm &&
      other.spaceBeforePt == spaceBeforePt &&
      other.spaceAfterPt == spaceAfterPt &&
      other.lineHeight == lineHeight &&
      other.keepWithNext == keepWithNext &&
      other.pageBreakBefore == pageBreakBefore &&
      other.listMarker == listMarker;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(runs),
    align,
    firstLineIndentMm,
    leftIndentMm,
    rightIndentMm,
    spaceBeforePt,
    spaceAfterPt,
    lineHeight,
    keepWithNext,
    pageBreakBefore,
    listMarker,
  );

  @override
  String toString() => 'DocParagraph(${align.name}, "$text")';
}

/// Jadval katagi (DOCX `w:tc`).
@immutable
class DocTableCell {
  const DocTableCell(this.paragraphs, {this.gridSpan = 1, this.mergedAbove = false});

  final List<DocParagraph> paragraphs;

  /// Nechta ustunni egallaydi (DOCX `w:gridSpan`).
  final int gridSpan;

  /// Yuqoridagi katak bilan tik birlashgan davomi (DOCX `w:vMerge` davomi):
  /// yuqori chizig'i chizilmaydi; matni odatda bo'sh (mazmun yuqori katakda).
  final bool mergedAbove;

  @override
  bool operator ==(Object other) =>
      other is DocTableCell &&
      listEquals(other.paragraphs, paragraphs) &&
      other.gridSpan == gridSpan &&
      other.mergedAbove == mergedAbove;

  @override
  int get hashCode => Object.hash(Object.hashAll(paragraphs), gridSpan, mergedAbove);
}

/// Jadval (DOCX `w:tbl`). Qatorlar varaqlar orasida bo'linmaydi (qator
/// sig'masa — keyingi varaqqa o'tadi).
final class DocTable extends DocBlock {
  const DocTable(
    this.rows, {
    this.columnWidths = const [],
    this.borders = true,
    this.leftIndentMm = 0,
    this.spaceBeforePt = 0,
    this.spaceAfterPt = 0,
  });

  /// Qatorlar → kataklar.
  final List<List<DocTableCell>> rows;

  /// Ustun enlari — jadval enining ulushlari (DOCX `w:tblGrid`, yig'indisi
  /// odatda 1; boshqacha bo'lsa — mutanosib). Bo'sh — teng ustunlar.
  final List<double> columnWidths;

  /// Kataklar chegarasi: false — "ko'rinmas" jadval (imzo qatori, ikki ustunli bosh).
  final bool borders;
  final double leftIndentMm;
  final double spaceBeforePt;
  final double spaceAfterPt;

  /// Eng ko'p ustun (Word chegarasi — 63): begona fayldagi katta son
  /// (`w:gridSpan="2000000000"`) xotirani to'ldirib yubormasin.
  static const maxColumns = 63;

  /// Ustunlar soni ([columnWidths] yoki eng keng qator), [maxColumns] dan oshmaydi.
  int get columnCount {
    if (columnWidths.isNotEmpty) return columnWidths.length < maxColumns ? columnWidths.length : maxColumns;
    var n = 0;
    for (final row in rows) {
      var w = 0;
      for (final c in row) {
        w += c.gridSpan < 1 ? 1 : (c.gridSpan > maxColumns ? maxColumns : c.gridSpan);
        if (w >= maxColumns) break;
      }
      if (w > n) n = w;
    }
    return n < maxColumns ? n : maxColumns;
  }

  @override
  bool operator ==(Object other) =>
      other is DocTable &&
      other.rows.length == rows.length &&
      Iterable<int>.generate(rows.length).every((i) => listEquals(other.rows[i], rows[i])) &&
      listEquals(other.columnWidths, columnWidths) &&
      other.borders == borders &&
      other.leftIndentMm == leftIndentMm &&
      other.spaceBeforePt == spaceBeforePt &&
      other.spaceAfterPt == spaceAfterPt;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(rows.map(Object.hashAll)),
    Object.hashAll(columnWidths),
    borders,
    leftIndentMm,
    spaceBeforePt,
    spaceAfterPt,
  );
}

/// Varaq bo'linishi (DOCX `w:br w:type="page"`): keyingi blok yangi varaqdan.
final class DocPageBreak extends DocBlock {
  const DocPageBreak();

  @override
  bool operator ==(Object other) => other is DocPageBreak;

  @override
  int get hashCode => (DocPageBreak).hashCode;
}

/// Varaq o'lchami, hoshiyalari va asosiy shrift. Standart — ish yuritishdagi
/// A4: 210 × 297 mm, chap 30, o'ng 15, yuqori va past 20 mm, 14 pt, qator
/// oralig'i 1,2. DOCX'dan kelsa — `w:sectPr` qiymatlari.
@immutable
class DocPageSpec {
  const DocPageSpec({
    this.widthMm = 210,
    this.heightMm = 297,
    this.marginLeftMm = 30,
    this.marginRightMm = 15,
    this.marginTopMm = 20,
    this.marginBottomMm = 20,
    this.baseFontPt = 14,
    this.lineHeight = 1.2,
  });

  static const a4 = DocPageSpec();

  /// 1 mm hujjat nuqtalarida (1 pt = 1/72 dyuym).
  static const ptPerMm = 72 / 25.4;

  final double widthMm;
  final double heightMm;
  final double marginLeftMm;
  final double marginRightMm;
  final double marginTopMm;
  final double marginBottomMm;
  final double baseFontPt;
  final double lineHeight;

  double get widthPt => widthMm * ptPerMm;
  double get heightPt => heightMm * ptPerMm;
  double get marginLeftPt => marginLeftMm * ptPerMm;
  double get marginRightPt => marginRightMm * ptPerMm;
  double get marginTopPt => marginTopMm * ptPerMm;
  double get marginBottomPt => marginBottomMm * ptPerMm;

  /// Matn ustuni (hoshiyalar ichi).
  double get contentWidthMm => widthMm - marginLeftMm - marginRightMm;
  double get contentWidthPt => contentWidthMm * ptPerMm;
  double get contentHeightPt => (heightMm - marginTopMm - marginBottomMm) * ptPerMm;

  /// Balandlik / en.
  double get aspectRatio => heightMm / widthMm;

  /// Bitta qator balandligi (asosiy shriftda).
  double get linePt => baseFontPt * lineHeight;

  @override
  bool operator ==(Object other) =>
      other is DocPageSpec &&
      other.widthMm == widthMm &&
      other.heightMm == heightMm &&
      other.marginLeftMm == marginLeftMm &&
      other.marginRightMm == marginRightMm &&
      other.marginTopMm == marginTopMm &&
      other.marginBottomMm == marginBottomMm &&
      other.baseFontPt == baseFontPt &&
      other.lineHeight == lineHeight;

  @override
  int get hashCode =>
      Object.hash(widthMm, heightMm, marginLeftMm, marginRightMm, marginTopMm, marginBottomMm, baseFontPt, lineHeight);
}
