// Bloklar → A4 varaqlar (hujjat nuqtalarida, bir marta o'lchanadi). Varaqlar
// har qanday ekranda bir xil bo'linadi (asl hujjatdagidek): matn tizimdagi
// matn kattaligiga qarab o'zgarmaydi (`TextScaler.noScaling`) — varaq barmoq
// bilan kattalashtirib o'qiladi; kattalashadigan matn — "O'qish" rejimida.
//
// Word'dagi bo'linish qoidalari:
// - har varaqda xatboshining kamida 2 qatori qoladi (osilgan qator nazorati);
// - sarlavha ([DocParagraph.keepWithNext]) keyingi blokning birinchi
//   qatorlari bilan bir varaqda — varaq oxirida yolg'iz qolmaydi (zanjir ham);
// - bo'lingan xatboshi bitta o'lchangan matn bo'lib qoladi, har varaq uning
//   "oynasini" chizadi — bo'linish oldidagi qator ham ikki chetga tekislangan;
// - varaq boshida "oldingi bo'shliq" tashlanadi; jadval qatori bo'linmaydi.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';

/// Varaqdagi bitta matn: o'lchangan [painter] ning [from]..[to] oralig'i
/// (painter koordinatalarida) — varaq matn ustunidagi [offset] ga qo'yiladi.
class DocPlacedText {
  DocPlacedText(this.painter, this.offset, this.fields, {this.from = 0, double? to}) : to = to ?? painter.height;

  final TextPainter painter;

  /// Oyna boshining joyi — matn ustuni ichida (pt, hoshiyalarsiz).
  final Offset offset;

  /// To'ldiriladigan joylar ([painter] matnidagi oraliqlar).
  final List<TextRange> fields;
  final double from;
  final double to;

  double get height => to - from;

  /// Oynadagi matn (ekran o'quvchi uchun; chekinish belgisisiz).
  String get text {
    final plain = painter.plainText;
    int at(double y) => painter.getPositionForOffset(Offset(0, y)).offset;
    final start = from <= 0.5 ? 0 : at(from + 0.5).clamp(0, plain.length);
    final end = to >= painter.height - 0.5 ? plain.length : at(to + 0.5).clamp(start, plain.length);
    return plain.substring(start, end).replaceAll('￼', '').trim();
  }
}

/// Jadval chizig'i (matn ustuni koordinatalarida, pt).
@immutable
class DocPlacedRule {
  const DocPlacedRule(this.from, this.to);

  final Offset from;
  final Offset to;
}

/// Bitta varaq: matnlar va chiziqlar.
class DocPage {
  DocPage(this.index, this.texts, this.rules) : text = texts.map((t) => t.text).where((s) => s.isNotEmpty).join('\n');

  /// 0 dan.
  final int index;
  final List<DocPlacedText> texts;
  final List<DocPlacedRule> rules;

  /// Varaq matni (ekran o'quvchi uchun) — bo'linish paytida bir marta olinadi.
  final String text;
}

/// Hujjatning varaqlarga bo'lingan ko'rinishi. [dispose] — o'lchangan
/// matnlar (TextPainter) bo'shatiladi; undan keyin chizilmaydi.
class DocLayout {
  DocLayout._(this.blocks, this.spec, this.pages, this.complete, this._painters);

  /// [blocks] ni [spec] varaqlariga bo'ladi. [maxPages] berilsa — shuncha
  /// varaqdan keyin to'xtaydi ([complete] = false; eskiz uchun).
  factory DocLayout.of(List<DocBlock> blocks, {DocPageSpec spec = DocPageSpec.a4, int? maxPages}) {
    final p = _Paginator(blocks, spec, maxPages)..run();
    return DocLayout._(blocks, spec, p.pages, p.complete, p.painters);
  }

  /// Shundan ko'p belgili hujjat bir urinishda emas, bo'lib-bo'lib bo'linadi
  /// ([build]) — bitta kadrga sig'maydi (telefonda ~24 000 belgi ≈ 10 bet).
  static const heavyChars = 24000;

  /// Bitta bo'lak (asosiy oqimda): shundan keyin navbat kadrlarga beriladi.
  static const slice = Duration(milliseconds: 6);

  /// Hujjatdagi matn belgilari soni (jadval kataklari bilan).
  static int charCount(List<DocBlock> blocks) {
    var n = 0;
    for (final b in blocks) {
      n += switch (b) {
        final DocParagraph p => p.text.length,
        final DocTable t => t.rows.fold<int>(
          0,
          (a, r) => a + r.fold<int>(0, (c, cell) => c + cell.paragraphs.fold<int>(0, (d, p) => d + p.text.length)),
        ),
        DocPageBreak() => 0,
      };
    }
    return n;
  }

  /// [DocLayout.of] ning bo'lib-bo'lib bajariladigani (2026-11-21, issiqlik
  /// tekshiruvi): asosiy oqimda har [slice] dan keyin navbat boshqa ishga
  /// (kadrlar, skelet to'lqini, "orqaga") beriladi — katta hujjat ilovani
  /// bir necha soniyaga qotirib qo'ymaydi. Natija [DocLayout.of] bilan aynan
  /// bir xil. [cancelled] true qaytarsa — to'xtaydi, o'lchangan matnlar
  /// bo'shatiladi va null qaytadi.
  static Future<DocLayout?> build(
    List<DocBlock> blocks, {
    DocPageSpec spec = DocPageSpec.a4,
    int? maxPages,
    Duration slice = DocLayout.slice,
    bool Function()? cancelled,
  }) async {
    final job = DocLayoutJob(blocks, spec: spec, maxPages: maxPages);
    while (true) {
      if (cancelled?.call() ?? false) {
        job.cancel();
        return null;
      }
      if (job.step(slice)) return job.result;
      // Navbatni kadrlarga beradi (keyingi bo'lak — keyingi voqealar aylanishida).
      await Future<void>.delayed(Duration.zero);
    }
  }

  final List<DocBlock> blocks;
  final DocPageSpec spec;
  final List<DocPage> pages;

  /// Hujjat oxirigacha bo'lingan ([maxPages] bilan to'xtatilmagan).
  final bool complete;

  final List<TextPainter> _painters;
  bool _disposed = false;

  int get pageCount => pages.length;

  /// Butun matn (ekran o'quvchi, testlar).
  String get text => pages.map((p) => p.text).where((s) => s.isNotEmpty).join('\n');

  bool get disposed => _disposed;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final p in _painters) {
      p.dispose();
    }
  }
}

/// Bo'linish ishi ([DocLayout.build] shu bilan ishlaydi): har [step] da
/// berilgan vaqt ichida navbatdagi bloklar (katta jadvalda — qatorlar)
/// joylashtiriladi. Har qadamda kamida bitta blok yoki qator.
class DocLayoutJob {
  DocLayoutJob(List<DocBlock> blocks, {DocPageSpec spec = DocPageSpec.a4, int? maxPages})
    : _p = _Paginator(blocks, spec, maxPages);

  final _Paginator _p;
  DocLayout? _result;
  bool _cancelled = false;

  /// Hamma bloklar joylashtirildi ([result] tayyor).
  bool get done => _result != null;

  /// Hozircha tayyor varaqlar.
  int get pageCount => _p.pages.length;

  /// Tayyor bo'linish (faqat [done] dan keyin).
  DocLayout get result => _result!;

  /// Hozircha o'lchangan matnlar — testlar uchun.
  @visibleForTesting
  Iterable<TextPainter> get debugPainters => _p.painters;

  /// [budget] vaqt ichida davom etadi; true — tugadi.
  bool step(Duration budget) {
    if (_result != null) return true;
    if (_cancelled) throw StateError('DocLayoutJob: cancelled');
    final watch = Stopwatch()..start();
    if (!_p.runUntil(() => watch.elapsed >= budget)) return false;
    _result = DocLayout._(_p.blocks, _p.spec, _p.pages, _p.complete, _p.painters);
    return true;
  }

  /// To'xtatadi va o'lchangan matnlarni bo'shatadi (tugagan bo'lsa — natija egasida).
  void cancel() {
    if (_result != null || _cancelled) return;
    _cancelled = true;
    for (final p in _p.painters) {
      p.dispose();
    }
  }
}

// ── O'lchash ─────────────────────────────────────────────────────────

sealed class _Measured {
  _Measured({this.before = 0, this.after = 0, this.keepNext = false, this.breakBefore = false});

  final double before;
  final double after;
  final bool keepNext;
  final bool breakBefore;
}

final class _MPara extends _Measured {
  _MPara({
    required this.painter,
    required this.x,
    required this.fields,
    required this.bottoms,
    this.marker,
    this.markerOffset = Offset.zero,
    super.before,
    super.after,
    super.keepNext,
    super.breakBefore,
  });

  final TextPainter painter;

  /// Matn ustunidagi chap joyi (chap chekinish).
  final double x;
  final List<TextRange> fields;

  /// Har qatorning pastki chizig'i (painter koordinatalarida, o'sib boradi).
  final List<double> bottoms;
  final TextPainter? marker;

  /// Belgi joyi — xatboshi boshiga nisbatan.
  final Offset markerOffset;

  double get height => painter.height;

  /// Varaq oxirida qolishi mumkin bo'lgan eng kichik bosh qismi: 4 va undan
  /// ko'p qatorli xatboshidan 2 qator, qisqasi bo'linmaydi — butunlay.
  double get minHead => bottoms.length >= 4 ? bottoms[1] : height;
}

final class _MRow {
  _MRow(this.height, this.texts, this.rules);

  final double height;

  /// Kataklardagi matnlar — qator boshiga nisbatan.
  final List<({TextPainter painter, Offset offset, List<TextRange> fields})> texts;
  final List<DocPlacedRule> rules;
}

/// Jadval: qatorlari kerak bo'lganda o'lchanadi ([row]) — juda katta jadval
/// ham bo'lib-bo'lib joylashtiriladi.
final class _MTable extends _Measured {
  _MTable({required this.x, required this.count, required _MRow Function(int r) measure, super.before, super.after})
    : _measureRow = measure;

  final double x;

  /// Qatorlar soni.
  final int count;
  final _MRow Function(int r) _measureRow;
  final _rows = <int, _MRow>{};

  _MRow row(int r) => _rows[r] ??= _measureRow(r);
}

final class _MBreak extends _Measured {}

class _Paginator {
  _Paginator(this.blocks, this.spec, this.maxPages);

  final List<DocBlock> blocks;
  final DocPageSpec spec;
  final int? maxPages;

  final pages = <DocPage>[];
  final painters = <TextPainter>[];
  late final List<_Measured?> _cache = List.filled(blocks.length, null);

  var _texts = <DocPlacedText>[];
  var _rules = <DocPlacedRule>[];
  var _y = 0.0;

  /// [maxPages] ga yetildi — joylashtirish to'xtadi.
  bool stopped = false;

  /// Hamma blok joylashtirildi.
  bool complete = false;

  static const _eps = 0.01;

  /// Ko'rinmas jadval chetlari (Word: 0,19 sm) va chegarali katak ichki chetlari.
  static const _cellPadMm = 1.9;
  static const _cellPadPt = 2.0;

  double get _room => spec.contentHeightPt - _y;
  bool get _hasContent => _texts.isNotEmpty || _rules.isNotEmpty;

  void _newPage() {
    pages.add(DocPage(pages.length, _texts, _rules));
    _texts = <DocPlacedText>[];
    _rules = <DocPlacedRule>[];
    _y = 0;
    final max = maxPages;
    if (max != null && pages.length >= max) stopped = true;
  }

  /// Navbatdagi blok va (jadval o'rtasida to'xtalgan bo'lsa) uning keyingi qatori.
  int _next = 0;
  int _row = 0;
  bool _finished = false;

  void run() => runUntil(null);

  /// Bloklarni [due] true bo'lguncha joylashtiradi (har chaqiruvda kamida
  /// bitta blok yoki jadval qatori). true — hammasi tugadi.
  bool runUntil(bool Function()? due) {
    var first = true;
    while (!_finished) {
      if (stopped || _next >= blocks.length) {
        _finish();
        break;
      }
      if (!first && due != null && due()) return false;
      first = false;
      final i = _next;
      switch (_measure(i)) {
        case final _MPara p:
          _para(i, p);
          _next++;
        case final _MTable t:
          final rest = _table(t, _row, due);
          if (rest != null) {
            _row = rest;
            return false;
          }
          _row = 0;
          _next++;
        case _MBreak():
          // Oxiridagi bo'linish bo'sh varaq qo'shmaydi.
          if (_hasContent && i < blocks.length - 1) _newPage();
          _next++;
      }
    }
    return true;
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    // To'xtash faqat joylashtirilmagan qism qolganda bo'ladi (bo'linish,
    // sarlavha zanjiri, keyingi varaq) — yakuniy varaq bundan mustasno.
    complete = !stopped;
    if (!stopped && (_hasContent || pages.isEmpty)) _newPage();
  }

  // ── Joylashtirish ──────────────────────────────────────────────────

  void _para(int i, _MPara p) {
    if (p.breakBefore && _hasContent) _newPage();
    if (stopped) return;
    if (_y > 0) _y += p.before;
    if (p.keepNext) {
      final need = _chainNeed(i);
      if (need > _room + _eps && _y > 0 && need <= spec.contentHeightPt) {
        _newPage();
        if (stopped) return;
      }
    }
    var from = 0.0;
    while (true) {
      if (p.height - from <= _room + _eps) {
        _put(p, from, p.height);
        break;
      }
      if (p.keepNext) {
        // Sarlavha bo'linmaydi: keyingi varaqqa (varaq boshida ham sig'masa — qanday bo'lsa shunday).
        if (_y == 0) {
          _put(p, from, p.height);
          break;
        }
        _newPage();
        if (stopped) return;
        continue;
      }
      final rest = [
        for (final b in p.bottoms)
          if (b > from + 0.5) b,
      ];
      var fit = rest.where((b) => b - from <= _room + _eps).length;
      if (fit >= rest.length) {
        _put(p, from, p.height);
        break;
      }
      // Har varaqda kamida 2 qatordan (osilgan qator nazorati).
      if (rest.length - fit < 2) fit = rest.length - 2;
      if (fit < 2) {
        if (_y == 0) {
          // Varaq boshida ham 2 qator sig'maydi (juda baland qator) — sig'gani.
          final any = math.max(1, rest.where((b) => b - from <= _room + _eps).length);
          if (any >= rest.length) {
            _put(p, from, p.height);
            break;
          }
          final cut = rest[any - 1];
          _put(p, from, cut);
          _newPage();
          if (stopped) return;
          from = cut;
          continue;
        }
        _newPage();
        if (stopped) return;
        continue;
      }
      final cut = rest[fit - 1];
      _put(p, from, cut);
      _newPage();
      if (stopped) return;
      from = cut;
    }
    _y = math.min(spec.contentHeightPt, _y + p.after);
  }

  void _put(_MPara p, double from, double to) {
    final marker = p.marker;
    if (marker != null && from == 0) {
      _texts.add(DocPlacedText(marker, Offset(p.x, _y) + p.markerOffset, const []));
    }
    _texts.add(DocPlacedText(p.painter, Offset(p.x, _y), p.fields, from: from, to: to));
    _y += to - from;
  }

  /// Sarlavhalar zanjiri va keyingi blokning birinchi qatorlari uchun joy.
  double _chainNeed(int i) {
    var need = 0.0;
    var j = i;
    while (j < blocks.length) {
      final m = _measure(j);
      if (m is! _MPara || !m.keepNext) break;
      need += (j == i ? 0 : m.before) + m.height;
      j++;
    }
    if (j < blocks.length) {
      switch (_measure(j)) {
        case final _MPara m:
          need += m.before + m.minHead;
        case final _MTable m:
          need += m.before + (m.count == 0 ? 0 : m.row(0).height);
        case _MBreak():
          break;
      }
    }
    return need;
  }

  /// Jadval qatorlarini [from] dan joylashtiradi. [due] true bo'lsa (kamida
  /// bitta qatordan keyin) to'xtab, keyingi qator raqamini qaytaradi; tugasa — null.
  int? _table(_MTable t, int from, bool Function()? due) {
    if (stopped) return null;
    if (from == 0 && _y > 0) _y += t.before;
    for (var r = from; r < t.count; r++) {
      if (r > from && due != null && due()) return r;
      final row = t.row(r);
      if (row.height > _room + _eps && _y > 0) {
        _newPage();
        if (stopped) return null;
      }
      for (final c in row.texts) {
        _texts.add(DocPlacedText(c.painter, c.offset + Offset(t.x, _y), c.fields));
      }
      for (final rule in row.rules) {
        _rules.add(DocPlacedRule(rule.from + Offset(t.x, _y), rule.to + Offset(t.x, _y)));
      }
      _y += row.height;
    }
    _y = math.min(spec.contentHeightPt, _y + t.after);
    return null;
  }

  // ── O'lchash ───────────────────────────────────────────────────────

  _Measured _measure(int i) => _cache[i] ??= switch (blocks[i]) {
    final DocParagraph p => _measurePara(p, spec.contentWidthPt),
    final DocTable t => _measureTable(t),
    DocPageBreak() => _MBreak(),
  };

  TextStyle _style(DocRun r, {required double lineHeight}) => TextStyle(
    fontWeight: r.bold ? FontWeight.w700 : FontWeight.w400,
    fontStyle: r.italic ? FontStyle.italic : FontStyle.normal,
    fontSize: spec.baseFontPt * r.sizeFactor.clamp(0.5, 3.0),
    height: lineHeight,
    decoration: r.underline ? TextDecoration.underline : null,
    decorationColor: r.placeholder ? DocPalette.accent : DocPalette.ink,
    color: r.placeholder ? DocPalette.accent : DocPalette.ink,
  );

  TextStyle _base(double lineHeight) => TextStyle(
    fontFamily: DocPalette.serif,
    fontFamilyFallback: DocPalette.fallback,
    fontSize: spec.baseFontPt,
    height: lineHeight,
    color: DocPalette.ink,
    leadingDistribution: TextLeadingDistribution.even,
  );

  _MPara _measurePara(DocParagraph p, double width) {
    final mm = DocPageSpec.ptPerMm;
    final lineHeight = p.lineHeight ?? spec.lineHeight;
    final left = math.max(0.0, p.leftIndentMm * mm);
    final right = math.max(0.0, p.rightIndentMm * mm);
    final textWidth = math.max(24.0, width - left - right);
    final first = p.listMarker == null ? (p.firstLineIndentMm * mm).clamp(0.0, textWidth * 0.5) : 0.0;
    final runs = p.runs.where((r) => r.text.isNotEmpty).toList();
    final fields = <TextRange>[];
    final children = <InlineSpan>[];
    var at = 0;
    if (first > 0) {
      children.add(WidgetSpan(child: SizedBox(width: first, height: 1)));
      at = 1;
    }
    if (runs.isEmpty) {
      // Bo'sh xatboshi — bitta bo'sh qator (Word kabi).
      children.add(const TextSpan(text: ' '));
    }
    for (final r in runs) {
      children.add(
        TextSpan(
          text: r.text,
          style: _style(r, lineHeight: lineHeight),
        ),
      );
      if (r.placeholder) fields.add(TextRange(start: at, end: at + r.text.length));
      at += r.text.length;
    }
    final painter = TextPainter(
      text: TextSpan(style: _base(lineHeight), children: children),
      textAlign: switch (p.align) {
        DocAlign.start => TextAlign.left,
        DocAlign.center => TextAlign.center,
        DocAlign.end => TextAlign.right,
        DocAlign.justify => TextAlign.justify,
      },
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    );
    if (first > 0) {
      painter.setPlaceholderDimensions([
        PlaceholderDimensions(size: Size(first, 1), alignment: ui.PlaceholderAlignment.bottom),
      ]);
    }
    painter.layout(minWidth: textWidth, maxWidth: textWidth);
    painters.add(painter);
    final bottoms = [for (final m in painter.computeLineMetrics()) m.baseline + m.descent];

    TextPainter? marker;
    var markerOffset = Offset.zero;
    final markerText = p.listMarker?.trim() ?? '';
    if (markerText.isNotEmpty) {
      final style = runs.isEmpty ? const TextStyle() : _style(runs.first, lineHeight: lineHeight);
      marker = TextPainter(
        text: TextSpan(
          style: _base(lineHeight),
          children: [TextSpan(text: markerText, style: style)],
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      painters.add(marker);
      final hang = p.firstLineIndentMm < 0 ? -p.firstLineIndentMm * mm : marker.width + 2 * mm;
      final dy =
          painter.computeDistanceToActualBaseline(TextBaseline.alphabetic) -
          marker.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      markerOffset = Offset(math.max(-left - spec.marginLeftPt, -hang), dy);
    }
    return _MPara(
      painter: painter,
      x: left,
      fields: fields,
      bottoms: bottoms,
      marker: marker,
      markerOffset: markerOffset,
      before: p.spaceBeforePt,
      after: p.spaceAfterPt,
      keepNext: p.keepWithNext,
      breakBefore: p.pageBreakBefore,
    );
  }

  _MTable _measureTable(DocTable t) {
    final mm = DocPageSpec.ptPerMm;
    final x = math.max(0.0, t.leftIndentMm * mm);
    final width = math.max(48.0, spec.contentWidthPt - x);
    final cols = math.max(1, t.columnCount);
    var fractions = t.columnWidths.length == cols ? [for (final w in t.columnWidths) math.max(0.0, w)] : <double>[];
    final sum = fractions.fold<double>(0, (a, b) => a + b);
    if (fractions.isEmpty || sum <= 0) {
      fractions = List.filled(cols, 1 / cols);
    } else {
      fractions = [for (final f in fractions) f / sum];
    }
    final edges = <double>[0];
    for (final f in fractions) {
      edges.add(edges.last + f * width);
    }
    final padX = t.borders ? _cellPadMm * mm : 0.0;
    final padY = t.borders ? _cellPadPt : 0.0;

    // Har qatorning kataklari: ustun boshi va eni (birlashgan kataklar ham).
    List<({int col, int span, DocTableCell cell})> grid(List<DocTableCell> row) {
      final out = <({int col, int span, DocTableCell cell})>[];
      var col = 0;
      for (final c in row) {
        if (col >= cols) break;
        final span = c.gridSpan.clamp(1, cols - col);
        out.add((col: col, span: span, cell: c));
        col += span;
      }
      return out;
    }

    final grids = [for (final r in t.rows) grid(r)];
    _MRow measureRow(int r) {
      final texts = <({TextPainter painter, Offset offset, List<TextRange> fields})>[];
      var height = 0.0;
      for (final g in grids[r]) {
        final cellX = edges[g.col];
        final cellW = edges[g.col + g.span] - cellX;
        var y = padY;
        for (var k = 0; k < g.cell.paragraphs.length; k++) {
          final m = _measurePara(g.cell.paragraphs[k], math.max(12.0, cellW - 2 * padX));
          if (k > 0) y += m.before;
          final marker = m.marker;
          if (marker != null) {
            texts.add((painter: marker, offset: Offset(cellX + padX + m.x, y) + m.markerOffset, fields: const []));
          }
          texts.add((painter: m.painter, offset: Offset(cellX + padX + m.x, y), fields: m.fields));
          y += m.height + m.after;
        }
        height = math.max(height, y + padY);
      }
      if (grids[r].isEmpty) height = spec.linePt;
      final rules = <DocPlacedRule>[];
      if (t.borders) {
        bool continuesBelow(int col) =>
            r + 1 < grids.length && grids[r + 1].any((g) => g.col == col && g.cell.mergedAbove);
        for (final g in grids[r]) {
          final x0 = edges[g.col];
          final x1 = edges[g.col + g.span];
          if (!g.cell.mergedAbove) rules.add(DocPlacedRule(Offset(x0, 0), Offset(x1, 0)));
          if (!continuesBelow(g.col)) rules.add(DocPlacedRule(Offset(x0, height), Offset(x1, height)));
          rules
            ..add(DocPlacedRule(Offset(x0, 0), Offset(x0, height)))
            ..add(DocPlacedRule(Offset(x1, 0), Offset(x1, height)));
        }
      }
      return _MRow(height, texts, rules);
    }

    return _MTable(x: x, count: grids.length, measure: measureRow, before: t.spaceBeforePt, after: t.spaceAfterPt);
  }
}
