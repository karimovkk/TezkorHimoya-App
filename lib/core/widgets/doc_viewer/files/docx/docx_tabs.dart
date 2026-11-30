// Tabulyatsiya (Word'dagi `w:tab`). Hujjat ko'ruvchisining xatboshisida tab
// to'xtashlari yo'q, shuning uchun tab bilan tekislangan qator ("Toshkent sh.
// → 20.11.2026", "Direktor ____ F.I.Sh.", "Ism:……………") chegarasiz bir qatorli
// jadvalga aylantiriladi: har bo'lak to'xtash joyida va turiga ko'ra
// tekislangan (chap, o'rta, o'ng). Joylar Word qoidalari bilan hisoblanadi:
// - maxsus to'xtashlar (`w:tabs`), ulardan keyin standart oraliq (`w:defaultTabStop`);
// - osilgan chekinishda chap chekinishda yashirin to'xtash;
// - bo'lak eni PT Serif'ning o'rtacha harf enlari bilan taxminlanadi (aniq
//   o'lchov — ko'ruvchida; xato bo'lsa ham ustunlar zaxira bilan olinadi).
// Ustunlar sig'masa — null: xatboshi oddiy matn bo'ladi (tab — bo'shliqlar).
import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_props.dart';

/// Tab bilan ajratilgan bo'lak: [tabs] — undan oldingi tablar soni (birinchisida 0).
typedef DocxTabSegment = ({List<DocRun> runs, int tabs});

/// Xatboshining tab to'xtashlari. Hamma joylar matn ustunining chap chetidan, twip'da.
class DocxTabStops {
  DocxTabStops({
    required List<DocxTabStop> stops,
    required double defaultStop,
    required this.left,
    required this.first,
    required this.columnEnd,
  }) : _stops = [
         for (final s in stops)
           if (s.kind != DocxTabKind.bar && s.kind != DocxTabKind.clear) s,
       ]..sort((a, b) => a.pos.compareTo(b.pos)),
       _default = defaultStop >= 36 ? defaultStop : 720;

  final List<DocxTabStop> _stops;
  final double _default;

  /// Chap chekinish.
  final double left;

  /// Birinchi qator chekinishi (chap chekinishga nisbatan; manfiy — osilgan).
  final double first;

  /// Matn tugaydigan joy (ustun eni − o'ng chekinish).
  final double columnEnd;

  /// [x] dan keyingi to'xtash: eng yaqin maxsus to'xtash (osilgan chekinishning
  /// yashirin to'xtashi bilan); ular tugagach — standart oraliq bo'yicha.
  DocxTabStop next(double x) {
    DocxTabStop? best;
    for (final s in _stops) {
      if (s.pos > x + 1) {
        best = s;
        break;
      }
    }
    if (first < 0 && left > x + 1 && (best == null || left < best.pos)) best = DocxTabStop(left, DocxTabKind.left);
    if (best != null) return best;
    final from = math.max(x, _stops.isEmpty ? 0.0 : _stops.last.pos);
    return DocxTabStop(((from + 1) / _default).floor() * _default + _default, DocxTabKind.left);
  }
}

/// Matn enini taxminlash (twip): PT Serif'ning o'rtacha harf enlari (em ulushi).
double docxTextWidth(Iterable<DocRun> runs, double basePt) {
  var w = 0.0;
  for (final r in runs) {
    var em = 0.0;
    for (final c in r.text.runes) {
      em += _em(c);
    }
    w += em * basePt * r.sizeFactor * 20 * (r.bold ? 1.06 : 1);
  }
  return w;
}

const _narrow = ".,;:!|'’‘ʻʼ`()[]{}ilIjtfr1";
const _wide = 'mwMWШЩЖМЮшщжмюФф@%';

double _em(int c) {
  if (c == 0x20 || c == 0xA0) return 0.25;
  final s = String.fromCharCode(c);
  if (_narrow.contains(s)) return 0.3;
  if (_wide.contains(s)) return 0.82;
  if (c == 0x2D) return 0.33;
  if ((c >= 0x41 && c <= 0x5A) || (c >= 0x410 && c <= 0x42F) || c == 0x40E || c == 0x401) return 0.66;
  return 0.5;
}

/// To'ldiruvchi belgi (`w:leader`).
String _leaderChar(String leader) => switch (leader) {
  'dot' => '.',
  'middleDot' => '·',
  'hyphen' => '-',
  _ => '_',
};

class _Cell {
  _Cell(this.runs, this.align, {required this.start, required this.end, this.anchor});

  final List<DocRun> runs;
  final DocAlign align;

  /// Matnning taxminiy boshi va oxiri.
  double start;
  double end;

  /// To'xtash joyi (o'ng va o'rta tekislangan bo'lak uchun).
  final double? anchor;

  /// Ustun chegaralari.
  double from = 0;
  double to = 0;
}

/// Tab bilan tekislangan qator → chegarasiz bir qatorli jadval ([DocTable]).
///
/// [segments] — birinchi bo'lak va keyingilari (oldidagi tablar soni bilan);
/// [width] — matn ustuni eni (twip; jadval chap chekinishdan shu chetgacha);
/// [paragraph] — katakdagi xatboshi (tekislanishi va birinchi qator chekinishi, mm).
/// Ustunlar sig'masa yoki bo'lak bitta qolsa — null.
DocTable? docxTabTable({
  required List<DocxTabSegment> segments,
  required DocxTabStops stops,
  required double basePt,
  required double width,
  required DocParagraph Function(List<DocRun> runs, DocAlign align, double firstLineMm) paragraph,
  double spaceBeforePt = 0,
  double spaceAfterPt = 0,
}) {
  const minWidth = 200.0;
  const gap = 80.0;
  final left = math.max(0.0, stops.left);
  final end = math.min(width, stops.columnEnd);
  if (segments.isEmpty || end - left < 1440) return null;

  // 1) Bo'laklar joyi (Word kabi: har tab keyingi to'xtashga o'tadi).
  final start0 = left + stops.first;
  final cells = <_Cell>[
    _Cell(
      [...segments.first.runs],
      DocAlign.start,
      start: start0,
      end: start0 + docxTextWidth(segments.first.runs, basePt),
    ),
  ];
  var pos = cells.first.end;
  var textEnd = pos;
  for (var k = 1; k < segments.length; k++) {
    final seg = segments[k];
    var stop = stops.next(pos);
    for (var t = 1; t < seg.tabs; t++) {
      stop = stops.next(stop.pos);
    }
    final at = math.min(stop.pos, end);
    pos = at;
    final blank = seg.runs.every((r) => r.text.trim().isEmpty);
    final leader = stop.leader;
    if (blank) {
      // Matnsiz tab: faqat to'ldiruvchi chiziq ("Ism: ________") — oldingi bo'lak oxiriga.
      if (leader != null && at > textEnd + minWidth) {
        final last = cells.last;
        last.runs.add(_leaderRun(leader, at - textEnd, basePt, last.runs));
        last.end = at;
        textEnd = at;
      }
      continue;
    }
    final w = docxTextWidth(seg.runs, basePt);
    final runs = [...seg.runs];
    late _Cell cell;
    switch (stop.kind) {
      case DocxTabKind.right || DocxTabKind.decimal:
        final s = math.max(textEnd + gap, at - w);
        cell = _Cell(runs, DocAlign.end, start: s, end: math.max(at, s + w), anchor: at);
      case DocxTabKind.center:
        final s = math.max(textEnd + gap, at - w / 2);
        cell = _Cell(runs, DocAlign.center, start: s, end: s + w, anchor: at);
      default:
        final s = math.max(at, textEnd);
        cell = _Cell(runs, DocAlign.start, start: s, end: s + w);
    }
    if (leader != null && cell.start > textEnd + minWidth) {
      final fill = _leaderRun(leader, cell.start - textEnd, basePt, runs);
      if (cell.align == DocAlign.start) {
        cells.last
          ..runs.add(fill)
          ..end = cell.start;
      } else {
        // O'ngga tekislangan bo'lak: chiziq uning oldida, bir katakda.
        runs.insert(0, fill);
        cell.start = textEnd + gap;
      }
    }
    cells.add(cell);
    textEnd = cell.end;
    pos = cell.end;
  }
  final leaders = cells.length == 1 && cells.first.runs.length > segments.first.runs.length;
  if (cells.length < 2 && !leaders) return null;

  // 2) Ustun chegaralari: chap tekislangan bo'lak — to'xtashdan; o'ng va o'rta —
  //    zaxira bilan (taxmin xato bo'lsa ham matn qatoriga sig'sin).
  cells.first.from = left;
  for (var i = 1; i < cells.length; i++) {
    final c = cells[i];
    final w = c.end - c.start;
    final from = switch (c.align) {
      DocAlign.end => math.max(cells[i - 1].end + gap, c.end - w * 1.3 - 160),
      DocAlign.center => math.max(cells[i - 1].end + gap, c.start - w * 0.15 - 80),
      _ => c.start,
    };
    c.from = math.max(from, cells[i - 1].from + minWidth);
  }
  for (var i = 0; i < cells.length; i++) {
    final c = cells[i];
    final next = i + 1 < cells.length ? cells[i + 1].from : end;
    c.to = switch (c.align) {
      DocAlign.end => math.min(next, math.max(c.anchor ?? c.end, c.from + minWidth)),
      DocAlign.center => math.min(next, c.end + (c.end - c.start) * 0.15 + 80),
      _ => next,
    };
    if (c.to - c.from < minWidth || c.from < left - 1 || c.to > end + 1) return null;
  }

  // 3) Ustunlar (oraliqlar — bo'sh kataklar) va ulushlar.
  final total = width - left;
  final columns = <double>[];
  final row = <DocTableCell>[];
  var x = left;
  for (var i = 0; i < cells.length; i++) {
    final c = cells[i];
    if (c.from > x + 1) {
      columns.add(c.from - x);
      row.add(const DocTableCell([]));
    }
    columns.add(c.to - math.max(c.from, x));
    row.add(DocTableCell([paragraph(c.runs, c.align, i == 0 ? (c.start - left) * 25.4 / 1440 : 0)]));
    x = c.to;
  }
  if (width > x + 1) {
    columns.add(width - x);
    row.add(const DocTableCell([]));
  } else if (width > x) {
    // Yaxlitlash qoldig'i (1 twip'dan kam) — oxirgi ustunga.
    columns[columns.length - 1] += width - x;
  }
  return DocTable(
    [row],
    columnWidths: [for (final c in columns) c / total],
    borders: false,
    leftIndentMm: left * 25.4 / 1440,
    spaceBeforePt: spaceBeforePt,
    spaceAfterPt: spaceAfterPt,
  );
}

/// [width] (twip) ni to'ldiradigan belgi qatori (taxmin, sig'ishi uchun ~85 %).
DocRun _leaderRun(String leader, double width, double basePt, List<DocRun> near) {
  final ch = _leaderChar(leader);
  final size = near.isEmpty ? 1.0 : near.last.sizeFactor;
  final one = _em(ch.codeUnitAt(0)) * basePt * size * 20;
  final count = one <= 0 ? 0 : (width * 0.85 / one).floor().clamp(1, 200);
  return DocRun(ch * count, sizeFactor: size);
}
