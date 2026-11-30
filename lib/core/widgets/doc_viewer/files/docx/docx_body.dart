import 'dart:math' as math;

import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_numbering.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_props.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_styles.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_tabs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_xml.dart';

/// "Bitta" qator oralig'i hujjat shriftiga nisbatan (Times New Roman'da Word
/// "Одинарный" ≈ 1,15 em) — `w:lineRule="auto"` ko'paytuvchisi shunga ko'paytiriladi.
const docxSingleLine = 1.15;

/// `w:body` → hujjat ko'ruvchisi bloklari ([DocParagraph], [DocTable],
/// [DocPageBreak]).
///
/// Xossalar Word tartibida jamlanadi: hujjat standartlari → jadval uslubi →
/// paragraf uslubi → ro'yxat darajasi → to'g'ridan-to'g'ri (`w:pPr`); matn
/// bo'lagida: … → belgi uslubi (`w:rStyle`) → `w:rPr`.
/// - Ko'rinadigan matn: `w:t`, tab, qator va varaq bo'linishi, belgilar
///   (`w:sym`), maydon natijasi (kodi emas), tuzatishlarda qo'shilgani
///   (o'chirilgani emas), formula matni, matn qutilari (xatboshidan keyin).
/// - Noma'lum o'rovchi elementlar ichidagi matn saqlanadi.
/// - Rasmlar, kolontitullar, izohlar va izoh havolalari ko'rsatilmaydi.
class DocxBody {
  DocxBody({
    required this.n,
    required this.styles,
    required this.numbering,
    required this.spec,
    required this.defaultTab,
  });

  final DocxNames n;
  final DocxStyles styles;
  final DocxNumbering numbering;
  final DocPageSpec spec;

  /// Standart tab oralig'i (twip, `w:defaultTabStop`).
  final double defaultTab;

  late final double _baseHalf = spec.baseFontPt * 2;
  late final double _columnTw = spec.contentWidthMm * 1440 / 25.4;

  /// Oldingi xatboshi (kontekstli oraliq uchun): ro'yxatdagi joyi, uslubi.
  ({List<DocBlock> list, int index, String? style, bool contextual})? _prev;

  /// Eng ko'p xatboshi (jadval kataklaridagilari ham): undan ko'pi bo'lsa
  /// hujjat "juda katta" — ko'ruvchi xotira va vaqtni tejaydi (~400 bet).
  static const maxParagraphs = 25000;

  /// Jadval qatoridagi kataklar (`w:gridSpan`, `w:gridBefore/After`) chegarasi
  /// ([DocTable.maxColumns]): begona fayldagi katta son xotirani to'ldirmasin.
  static int _span(String? raw, {int min = 1}) {
    final v = int.tryParse(raw ?? '') ?? min;
    return v < min ? min : (v > DocTable.maxColumns ? DocTable.maxColumns : v);
  }

  int _paragraphs = 0;

  List<DocBlock> read(XmlElement body) {
    final out = <DocBlock>[];
    _blocks(body, out, cell: false);
    // Hujjat oxiridagi bo'sh xatboshilar (Word'ning yakuniy belgisi) — bo'sh varaq qo'shmasin.
    while (out.isNotEmpty && (_isBlank(out.last) || out.last is DocPageBreak)) {
      out.removeLast();
    }
    return out;
  }

  // ── Bloklar ────────────────────────────────────────────────────────

  /// [container] ichidagi xatboshi va jadvallar. [cell] — jadval katagi yoki
  /// matn qutisi: faqat xatboshilar (ichki jadval xatboshilarga yoyiladi,
  /// varaq bo'linishi va tab jadvali yo'q).
  void _blocks(XmlElement container, List<DocBlock> out, {required bool cell, DocxStyleProps? table}) {
    for (final e in container.childElements) {
      final q = e.name.qualified;
      if (q == n.q('p')) {
        _paragraph(e, out, cell: cell, table: table);
      } else if (q == n.q('tbl')) {
        _prev = null;
        if (cell) {
          _flatten(e, out);
        } else {
          final t = _table(e);
          if (t != null) out.add(t);
        }
      } else if (q == n.q('sdt')) {
        final content = n.child(e, 'sdtContent');
        if (content != null) _blocks(content, out, cell: cell, table: table);
      } else if (n.isMc(e, 'AlternateContent')) {
        final choice = _choice(e);
        if (choice != null) _blocks(choice, out, cell: cell, table: table);
      } else if (_skipBlock.contains(e.name.local)) {
        continue;
      } else {
        // Noma'lum o'rovchi (`w:customXml` va h.k.) — ichidagi matn saqlanadi.
        _blocks(e, out, cell: cell, table: table);
      }
    }
  }

  static const _skipBlock = {
    'sectPr',
    'tblPr',
    'tblGrid',
    'trPr',
    'tcPr',
    'tblPrEx',
    'bookmarkStart',
    'bookmarkEnd',
    'commentRangeStart',
    'commentRangeEnd',
    'permStart',
    'permEnd',
    'proofErr',
    'altChunk',
    'sdtPr',
    'sdtEndPr',
    'moveFromRangeStart',
    'moveFromRangeEnd',
    'moveToRangeStart',
    'moveToRangeEnd',
  };

  /// `mc:AlternateContent` — birinchi `mc:Choice` (bo'lmasa `mc:Fallback`):
  /// ikkalasida bir xil matn, ikki marta chiqmasin.
  XmlElement? _choice(XmlElement e) {
    XmlElement? fallback;
    for (final c in e.childElements) {
      if (n.isMc(c, 'Choice')) return c;
      if (n.isMc(c, 'Fallback')) fallback ??= c;
    }
    return fallback;
  }

  // ── Jadval ─────────────────────────────────────────────────────────

  DocTable? _table(XmlElement tbl) {
    final tblPr = n.child(tbl, 'tblPr');
    final style = styles.table(n.val(n.child(tblPr, 'tblStyle')));
    var borders = DocxStyles.bordersOf(n, n.child(tblPr, 'tblBorders')) ?? style.borders;
    final grid = [
      for (final g in n.children(n.child(tbl, 'tblGrid'), 'gridCol').take(DocTable.maxColumns))
        math.max(0.0, docxTwips(n.attr(g, 'w')) ?? 0),
    ];
    final rows = <List<DocTableCell>>[];
    var cells = 0;
    var bordered = 0;
    for (final tr in _rows(tbl)) {
      final trPr = n.child(tr, 'trPr');
      final before = _span(n.val(n.child(trPr, 'gridBefore')), min: 0);
      final after = _span(n.val(n.child(trPr, 'gridAfter')), min: 0);
      final row = <DocTableCell>[if (before > 0) DocTableCell(const [], gridSpan: before)];
      for (final tc in _cells(tr)) {
        final tcPr = n.child(tc, 'tcPr');
        final vMerge = n.child(tcPr, 'vMerge');
        cells++;
        if (DocxStyles.bordersOf(n, n.child(tcPr, 'tcBorders')) == true) bordered++;
        final content = <DocBlock>[];
        _prev = null;
        _blocks(tc, content, cell: true, table: style);
        row.add(
          DocTableCell(
            content.whereType<DocParagraph>().toList(),
            gridSpan: _span(n.val(n.child(tcPr, 'gridSpan'))),
            mergedAbove: vMerge != null && (n.val(vMerge) ?? 'continue') == 'continue',
          ),
        );
      }
      if (after > 0) row.add(DocTableCell(const [], gridSpan: after));
      if (row.isNotEmpty) rows.add(row);
    }
    _prev = null;
    if (rows.isEmpty) return null;
    // Chegara katak darajasida berilgan (jadval uslubisiz) — ko'pchilik katakda bo'lsa.
    borders ??= cells > 0 && bordered * 2 >= cells;
    if (!borders && cells > 0 && bordered * 2 >= cells) borders = true;
    final total = grid.fold<double>(0, (a, b) => a + b);
    final ind = n.child(tblPr, 'tblInd');
    final indType = n.attr(ind, 'type');
    final indent = indType == null || indType == 'dxa' ? docxTwips(n.attr(ind, 'w')) ?? 0 : 0.0;
    return DocTable(
      rows,
      columnWidths: total > 0 ? [for (final g in grid) g / total] : const [],
      borders: borders,
      leftIndentMm: math.max(0, docxMm(indent)),
    );
  }

  Iterable<XmlElement> _rows(XmlElement tbl) sync* {
    for (final e in tbl.childElements) {
      if (n.isW(e, 'tr')) {
        yield e;
      } else if (n.isW(e, 'sdt')) {
        yield* _rows(n.child(e, 'sdtContent') ?? e);
      } else if (n.isW(e, 'customXml')) {
        yield* _rows(e);
      }
    }
  }

  Iterable<XmlElement> _cells(XmlElement tr) sync* {
    for (final e in tr.childElements) {
      if (n.isW(e, 'tc')) {
        yield e;
      } else if (n.isW(e, 'sdt')) {
        yield* _cells(n.child(e, 'sdtContent') ?? e);
      } else if (n.isW(e, 'customXml')) {
        yield* _cells(e);
      }
    }
  }

  /// Katak ichidagi jadval — xatboshilarga yoyiladi (qatorma-qator).
  void _flatten(XmlElement tbl, List<DocBlock> out) {
    final style = styles.table(n.val(n.child(n.child(tbl, 'tblPr'), 'tblStyle')));
    for (final tr in _rows(tbl)) {
      for (final tc in _cells(tr)) {
        _blocks(tc, out, cell: true, table: style);
      }
    }
  }

  // ── Xatboshi ───────────────────────────────────────────────────────

  void _paragraph(XmlElement p, List<DocBlock> out, {required bool cell, DocxStyleProps? table}) {
    if (++_paragraphs > maxParagraphs) throw DocFileException(DocFileProblem.tooLarge);
    final pPr = n.child(p, 'pPr');
    final direct = DocxParaProps.parse(pPr, n);
    final style = styles.paragraph(direct.styleId);
    var props = styles.defaultPara;
    var run = styles.defaultRun;
    if (table != null) {
      props = props.over(table.para);
      run = run.over(table.run);
    }
    props = props.over(style.para);
    run = run.over(style.run);
    final numId = direct.numId ?? style.para.numId;
    final ilvl = direct.numId != null ? direct.ilvl : (direct.ilvl ?? style.para.ilvl);
    final item = numbering.next(numId, ilvl);
    if (item != null) props = props.over(item.para);
    props = props.over(direct);
    final mark = run.over(DocxRunProps.parse(n.child(pPr, 'rPr'), n));

    final pieces = <_Piece>[];
    final floating = <DocBlock>[];
    _inline(p, run, pieces, floating, <bool>[]);

    final ctx = _Ctx(this, props, mark, item, cell: cell);
    final chunks = <List<_Piece>>[[]];
    for (final piece in pieces) {
      if (piece is _PageBreak) {
        chunks.add([]);
      } else {
        chunks.last.add(piece);
      }
    }
    for (var i = 0; i < chunks.length; i++) {
      if (i > 0) {
        _prev = null;
        if (!cell) out.add(const DocPageBreak());
      }
      _emit(chunks[i], ctx, out, first: i == 0, styleId: direct.styleId ?? '');
    }
    if (floating.isNotEmpty) {
      _prev = null;
      out.addAll(floating);
    }
    if (props.sectionBreak && !cell) {
      _prev = null;
      out.add(const DocPageBreak());
    }
  }

  /// Bitta bo'lak (varaq bo'linishlari orasidagi qism) → xatboshi yoki tab jadvali.
  void _emit(List<_Piece> pieces, _Ctx c, List<DocBlock> out, {required bool first, required String styleId}) {
    // Boshidagi tablar — birinchi qator chekinishi (to'xtashlar bo'yicha); ular
    // orasidagi bo'shliqlar tashlanadi, oxirgi tabdan keyingisi qoladi.
    var firstTw = first ? c.first : 0.0;
    var lead = 0;
    for (var i = 0; i < pieces.length; i++) {
      final piece = pieces[i];
      if (piece is _Tab) {
        firstTw = c.stops(firstTw).next(c.left + firstTw).pos - c.left;
        lead = i + 1;
      } else if (piece is! _Text || piece.text.trim().isNotEmpty || piece.text.contains('\n')) {
        break;
      }
    }
    final body = pieces.sublist(lead);
    final hasTab = body.any((x) => x is _Tab);
    var before = first ? c.before : 0.0;
    // Kontekstli oraliq: bir xil uslubdagi qo'shni xatboshilar orasida bo'shliq yo'q.
    final prev = _prev;
    final contextual = c.props.contextual ?? false;
    if (prev != null && identical(prev.list, out) && prev.index == out.length - 1 && prev.style == styleId) {
      if (contextual) before = 0;
      if (prev.contextual) {
        final last = out[prev.index];
        if (last is DocParagraph) out[prev.index] = _copy(last, spaceAfterPt: 0);
      }
    }
    final after = c.after;

    if (hasTab && !c.cell && c.marker == null && !body.any((x) => x is _Text && x.text.contains('\n'))) {
      final align = c.align;
      if (align == DocAlign.start || align == DocAlign.justify) {
        final segments = <DocxTabSegment>[];
        var runs = <DocRun>[];
        var tabs = 0;
        for (final x in body) {
          if (x is _Tab) {
            if (runs.isNotEmpty || segments.isEmpty) {
              segments.add((runs: _merge(runs), tabs: tabs));
              runs = <DocRun>[];
              tabs = 0;
            }
            tabs++;
          } else if (x is _Text) {
            runs.add(_docRun(x.text, x.props));
          }
        }
        segments.add((runs: _merge(runs), tabs: tabs));
        final manual = _manualListItem(segments, c, firstTw, before: before, after: after, first: first);
        if (manual != null) {
          out.add(manual);
          _prev = (list: out, index: out.length - 1, style: styleId, contextual: contextual);
          return;
        }
        final table = docxTabTable(
          segments: segments,
          stops: c.stops(firstTw),
          basePt: spec.baseFontPt,
          width: _columnTw,
          paragraph: (runs, align, firstMm) =>
              DocParagraph(runs, align: align, firstLineIndentMm: firstMm, lineHeight: c.lineHeight),
          spaceBeforePt: before,
          spaceAfterPt: after,
        );
        if (table != null) {
          out.add(table);
          _prev = null;
          return;
        }
      }
    }

    // Oddiy xatboshi: ichki tablar — keyingi to'xtashgacha bo'shliq.
    final runs = <DocRun>[];
    var x = c.left + firstTw;
    final stops = c.stops(firstTw);
    if (first && c.inlineMarker != null) {
      runs.add(_docRun(c.inlineMarker!, c.markerRun));
      x += docxTextWidth([runs.last], spec.baseFontPt);
    }
    for (final piece in body) {
      if (piece is _Text) {
        final r = _docRun(piece.text, piece.props);
        runs.add(r);
        final nl = piece.text.lastIndexOf('\n');
        x = nl >= 0 ? c.left : x;
        x += docxTextWidth([nl >= 0 ? DocRun(r.text.substring(nl + 1), sizeFactor: r.sizeFactor) : r], spec.baseFontPt);
      } else if (piece is _Tab) {
        final to = stops.next(x).pos;
        final space = 0.25 * spec.baseFontPt * 20;
        final count = ((to - x) / space).round().clamp(1, 40);
        runs.add(DocRun(' ' * count));
        x = to;
      }
    }
    final merged = _merge(runs);
    if (merged.isEmpty || merged.every((r) => r.text.isEmpty)) {
      // Bo'sh xatboshi — belgi o'lchamidagi bitta bo'sh qator.
      final size = _sizeFactor(c.mark);
      if ((size - 1).abs() > 0.01) merged.add(DocRun(' ', sizeFactor: size));
    }
    final marker = first ? c.marker : null;
    final hang = first ? c.hang : 0.0;
    out.add(
      DocParagraph(
        merged,
        align: c.align,
        firstLineIndentMm: marker != null ? -docxMm(hang) : docxMm(firstTw),
        // Ro'yxat bandining davomi (varaq bo'linishidan keyin) ham matn joyidan.
        leftIndentMm: docxMm(c.marker != null ? c.markerLeft : math.max(0, c.left)),
        rightIndentMm: docxMm(math.max(0, c.right)),
        spaceBeforePt: before,
        spaceAfterPt: after,
        lineHeight: c.lineHeight,
        keepWithNext: c.props.keepNext ?? false,
        pageBreakBefore: first && (c.props.pageBreakBefore ?? false),
        listMarker: marker,
      ),
    );
    _prev = (list: out, index: out.length - 1, style: styleId, contextual: contextual);
  }

  /// Qo'lda yozilgan ro'yxat bandi: qisqa belgi ("1.", "2.1.", "а)", "IV.", "•"),
  /// tab va matn → osilgan belgili xatboshi (matn tab to'xtashidan, keyingi
  /// qatorlar ham shu yerdan). Mos kelmasa — null.
  DocParagraph? _manualListItem(
    List<DocxTabSegment> segments,
    _Ctx c,
    double firstTw, {
    required double before,
    required double after,
    required bool first,
  }) {
    if (segments.length != 2 || segments[1].runs.every((r) => r.text.trim().isEmpty)) return null;
    final marker = segments[0].runs.map((r) => r.text).join().trim();
    if (marker.isEmpty || marker.length > 7 || !_markerPattern.hasMatch(marker)) return null;
    final stops = c.stops(firstTw);
    final start = c.left + firstTw;
    var stop = stops.next(start + docxTextWidth(segments[0].runs, spec.baseFontPt));
    for (var t = 1; t < segments[1].tabs; t++) {
      stop = stops.next(stop.pos);
    }
    if (stop.kind != DocxTabKind.left || stop.pos - start > 2880 || stop.pos >= stops.columnEnd - 1440) return null;
    final textAt = math.max(0.0, stop.pos);
    final body = [...segments[1].runs];
    if (body.isNotEmpty) {
      final r = body.first;
      body[0] = DocRun(
        r.text.trimLeft(),
        bold: r.bold,
        italic: r.italic,
        underline: r.underline,
        sizeFactor: r.sizeFactor,
      );
    }
    return DocParagraph(
      body,
      align: c.align,
      firstLineIndentMm: -docxMm(textAt - start),
      leftIndentMm: docxMm(textAt),
      rightIndentMm: docxMm(math.max(0, c.right)),
      spaceBeforePt: before,
      spaceAfterPt: after,
      lineHeight: c.lineHeight,
      keepWithNext: c.props.keepNext ?? false,
      pageBreakBefore: first && (c.props.pageBreakBefore ?? false),
      listMarker: marker,
    );
  }

  static final _markerPattern = RegExp(
    r'^(\d{1,3}(\.\d{1,3}){0,3}[.)]?|[IVXLCivxlc]{1,6}[.)]|[a-zA-Zа-яА-ЯёЁўЎқҚғҒҳҲ][.)]|\(\d{1,3}\)|[•·▪◦–—*-])$',
  );

  static DocParagraph _copy(DocParagraph p, {double? spaceAfterPt}) => DocParagraph(
    p.runs,
    align: p.align,
    firstLineIndentMm: p.firstLineIndentMm,
    leftIndentMm: p.leftIndentMm,
    rightIndentMm: p.rightIndentMm,
    spaceBeforePt: p.spaceBeforePt,
    spaceAfterPt: spaceAfterPt ?? p.spaceAfterPt,
    lineHeight: p.lineHeight,
    keepWithNext: p.keepWithNext,
    pageBreakBefore: p.pageBreakBefore,
    listMarker: p.listMarker,
  );

  static bool _isBlank(DocBlock b) => b is DocParagraph && b.listMarker == null && b.text.trim().isEmpty;

  // ── Matn bo'laklari ────────────────────────────────────────────────

  /// Xatboshi ichi: matn bo'laklari, havolalar, maydonlar, tuzatishlar …
  /// [field] — ochiq maydonlar: true — kodi (yashirin), false — natijasi.
  void _inline(XmlElement parent, DocxRunProps base, List<_Piece> out, List<DocBlock> floating, List<bool> field) {
    for (final e in parent.childElements) {
      final local = e.name.local;
      if (n.isW(e, 'r')) {
        _run(e, base, out, floating, field);
      } else if (n.isMc(e, 'AlternateContent')) {
        final choice = _choice(e);
        if (choice != null) _inline(choice, base, out, floating, field);
      } else if (n.isW(e, 'sdt')) {
        final content = n.child(e, 'sdtContent');
        if (content != null) _inline(content, base, out, floating, field);
      } else if (n.isMath(e)) {
        final text = e.descendants
            .whereType<XmlElement>()
            .where((x) => x.name.local == 't' && x.name.prefix == n.m)
            .map((x) => x.innerText)
            .join();
        if (text.isNotEmpty && !field.contains(true)) out.add(_Text(text, base));
      } else if (_skipInline.contains(local) && e.name.prefix == n.w) {
        continue;
      } else {
        // Havola, maydon, qo'shilgan tuzatish va noma'lum o'rovchilar — ichidagi matn.
        _inline(e, base, out, floating, field);
      }
    }
  }

  static const _skipInline = {
    'pPr',
    'rPr',
    'del',
    'moveFrom',
    'bookmarkStart',
    'bookmarkEnd',
    'proofErr',
    'permStart',
    'permEnd',
    'commentRangeStart',
    'commentRangeEnd',
    'moveFromRangeStart',
    'moveFromRangeEnd',
    'moveToRangeStart',
    'moveToRangeEnd',
    'sdtPr',
    'sdtEndPr',
  };

  void _run(XmlElement r, DocxRunProps base, List<_Piece> out, List<DocBlock> floating, List<bool> field) {
    final direct = DocxRunProps.parse(n.child(r, 'rPr'), n);
    final props = base.over(styles.character(direct.styleId)).over(direct);
    final hidden = props.vanish ?? false;
    for (final c in r.childElements) {
      final local = c.name.local;
      if (c.name.prefix != n.w) {
        if (n.isMc(c, 'AlternateContent')) _textBoxes(c, floating);
        continue;
      }
      switch (local) {
        case 'fldChar':
          switch (n.attr(c, 'fldCharType')) {
            case 'begin':
              field.add(true);
            case 'separate':
              if (field.isNotEmpty) field[field.length - 1] = false;
            case 'end':
              if (field.isNotEmpty) field.removeLast();
          }
        case 'drawing' || 'pict' || 'object':
          _textBoxes(c, floating);
      }
      if (hidden || field.contains(true)) continue;
      switch (local) {
        case 't':
          final text = _symbols(c.innerText);
          if (text.isNotEmpty) out.add(_Text(text, props));
        case 'tab' || 'ptab':
          out.add(const _Tab());
        case 'br':
          final type = n.attr(c, 'type');
          out.add(type == 'page' ? const _PageBreak() : _Text('\n', props));
        case 'cr':
          out.add(_Text('\n', props));
        case 'noBreakHyphen':
          out.add(_Text('\u2011', props));
        case 'softHyphen':
          out.add(_Text('\u00AD', props));
        case 'sym':
          final ch = _symbol(n.attr(c, 'char'));
          if (ch != null) out.add(_Text(ch, props));
      }
    }
  }

  /// Matn qutilari (`w:txbxContent`) — xatboshilari asosiy xatboshidan keyin.
  void _textBoxes(XmlElement e, List<DocBlock> floating) {
    if (n.isMc(e, 'AlternateContent')) {
      final choice = _choice(e);
      if (choice != null) _textBoxes(choice, floating);
      return;
    }
    for (final c in e.childElements) {
      if (n.isW(c, 'txbxContent')) {
        final saved = _prev;
        _blocks(c, floating, cell: true);
        _prev = saved;
      } else {
        _textBoxes(c, floating);
      }
    }
  }

  /// Belgili shriftlar (Symbol, Wingdings) belgilari: maxsus hududdagi
  /// (U+F0xx) belgilar — o'xshash Unicode belgi.
  static String _symbols(String text) {
    if (!text.runes.any((r) => r >= 0xF000 && r <= 0xF0FF)) return text;
    final b = StringBuffer();
    for (final r in text.runes) {
      if (r >= 0xF000 && r <= 0xF0FF) {
        b.write(_symbolOf(r - 0xF000) ?? '');
      } else {
        b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  /// `w:sym w:char` (o'n oltilik, `F0B7` yoki `B7`).
  static String? _symbol(String? hex) {
    final code = int.tryParse(hex ?? '', radix: 16);
    if (code == null) return null;
    return _symbolOf(code >= 0xF000 ? code - 0xF000 : code);
  }

  static String? _symbolOf(int c) => switch (c) {
    0xB7 || 0xA7 || 0x9F || 0x6C || 0x6E || 0xD8 || 0x76 => '•',
    0xA8 || 0x6F || 0x71 => '☐',
    0xFE || 0xFC => '☑',
    0xFD || 0x78 => '☒',
    0xD7 => '×',
    0xB1 => '±',
    0xAE => '→',
    >= 0x20 && < 0x7F => String.fromCharCode(c),
    _ => null,
  };

  DocRun _docRun(String text, DocxRunProps p) {
    final upper = (p.caps ?? false) || (p.smallCaps ?? false);
    return DocRun(
      upper ? text.toUpperCase() : text,
      bold: p.bold ?? false,
      italic: p.italic ?? false,
      underline: p.underline ?? false,
      sizeFactor: _sizeFactor(p),
    );
  }

  double _sizeFactor(DocxRunProps p) {
    var f = (p.halfPoints ?? _baseHalf) / _baseHalf;
    if ((p.smallCaps ?? false) && !(p.caps ?? false)) f *= 0.85;
    if (p.vertAlign == 'superscript' || p.vertAlign == 'subscript') f *= 0.65;
    return (f.clamp(0.3, 4.0) * 1000).roundToDouble() / 1000;
  }

  /// Yonma-yon bir xil ko'rinishdagi bo'laklar birlashtiriladi.
  static List<DocRun> _merge(List<DocRun> runs) {
    final out = <DocRun>[];
    for (final r in runs) {
      if (r.text.isEmpty) continue;
      final last = out.isEmpty ? null : out.last;
      if (last != null &&
          last.bold == r.bold &&
          last.italic == r.italic &&
          last.underline == r.underline &&
          last.placeholder == r.placeholder &&
          last.sizeFactor == r.sizeFactor) {
        out[out.length - 1] = DocRun(
          last.text + r.text,
          bold: r.bold,
          italic: r.italic,
          underline: r.underline,
          sizeFactor: r.sizeFactor,
        );
      } else {
        out.add(r);
      }
    }
    return out;
  }

  /// Qator oralig'i (ko'paytuvchi); [DocPageSpec.lineHeight] ga teng bo'lsa — null.
  double? lineHeightOf(DocxParaProps p, double fontPt) {
    final v = docxLineHeight(p, fontPt);
    if (v == null || (v - spec.lineHeight).abs() < 0.005) return null;
    return v;
  }
}

/// `w:spacing w:line/w:lineRule` → qator balandligi (shrift o'lchamiga ko'paytuvchi).
double? docxLineHeight(DocxParaProps p, double fontPt) {
  final line = p.line;
  if (line == null || line <= 0) return null;
  final pt = fontPt <= 0 ? 12 : fontPt;
  final v = switch (p.lineRule) {
    'exact' => line / 20 / pt,
    'atLeast' => math.max(docxSingleLine, line / 20 / pt),
    _ => line / 240 * docxSingleLine,
  };
  return (v.clamp(0.6, 4.0) * 1000).roundToDouble() / 1000;
}

/// Xatboshi hisoblari (twip va pt): chekinishlar, oraliqlar, ro'yxat belgisi.
class _Ctx {
  _Ctx(this.body, this.props, this.mark, DocxListItem? item, {required this.cell}) {
    left = props.left ?? 0;
    right = props.right ?? 0;
    first = props.first ?? 0;
    align = props.align ?? DocAlign.start;
    // Oraliq ko'pi bilan 400 pt (≈ 14 sm) — noto'g'ri qiymat varaqlarni bo'shatmasin.
    before = ((props.beforeAuto ?? false) ? 14 : (props.before ?? 0) / 20).clamp(0.0, 400.0).toDouble();
    after = ((props.afterAuto ?? false) ? 14 : (props.after ?? 0) / 20).clamp(0.0, 400.0).toDouble();
    final fontPt = body.spec.baseFontPt * body._sizeFactor(mark);
    lineHeight = body.lineHeightOf(props, fontPt);
    if (item != null && item.marker.isNotEmpty) {
      markerRun = mark.over(item.run);
      if (item.suffix == 'tab') {
        // Osilgan belgi: belgi birinchi qator boshida, matn — keyingi to'xtashda.
        final start = left + first;
        final width = docxTextWidth([
          DocRun(item.marker, sizeFactor: body._sizeFactor(markerRun)),
        ], body.spec.baseFontPt);
        var textAt = stops(first).next(start + width).pos;
        if (textAt - start > 2880) textAt = start + width + 120;
        marker = item.marker;
        markerLeft = math.max(0, textAt);
        hang = markerLeft - start;
      } else {
        inlineMarker = item.suffix == 'space' ? '${item.marker} ' : item.marker;
      }
    }
  }

  final DocxBody body;
  final DocxParaProps props;
  final DocxRunProps mark;
  final bool cell;

  late final double left;
  late final double right;
  late final double first;
  late final DocAlign align;
  late final double before;
  late final double after;
  late final double? lineHeight;

  /// Osilgan ro'yxat belgisi; [markerLeft] — matn boshlanadigan joy, [hang] — belgi chiqib turishi.
  String? marker;
  double markerLeft = 0;
  double hang = 0;

  /// Matn bilan bir qatordagi belgi (`w:suff` = `space`/`nothing`).
  String? inlineMarker;
  DocxRunProps markerRun = DocxRunProps.empty;

  /// Tab to'xtashlari ([firstTw] — joriy birinchi qator chekinishi).
  DocxTabStops stops(double firstTw) => DocxTabStops(
    stops: props.tabs ?? const [],
    defaultStop: body.defaultTab,
    left: left,
    first: firstTw,
    columnEnd: body._columnTw - math.max(0, right),
  );
}

sealed class _Piece {
  const _Piece();
}

final class _Text extends _Piece {
  const _Text(this.text, this.props);

  final String text;
  final DocxRunProps props;
}

final class _Tab extends _Piece {
  const _Tab();
}

final class _PageBreak extends _Piece {
  const _PageBreak();
}
