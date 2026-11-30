import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';

/// "O'qish" rejimi (Word/Google Docs'dagi "mobil ko'rinish"): hujjat
/// tuzilishini saqlagan holda telefon eniga qayta oqiziladi — PT Serif 17,
/// qator oralig'i 1,5, tizimdagi matn kattaligiga qarab o'sadi; ranglar
/// temadan (qorong'ida — qorong'i). Xatboshilar chapdan (tor ustunda ikki
/// chetga tekislash katta bo'shliqlar qoldiradi), o'rtadagi va o'ngdagi
/// qatorlar joyida. "Kimga/kimdan" bloki keng joyda o'ngga suriladi, tor
/// joyda yoki katta matnda — to'liq enda, chapida ingichka chiziq. Jadval —
/// chegarali kataklar (ko'p ustunli bo'lsa yonga suriladi); ko'rinmas jadval
/// (imzo qatori) — kataklar yonma-yon, sig'masa ostma-ost.
///
/// O'zi suriladi (dangasa ro'yxat). Boshqa ro'yxat ichiga qo'yish uchun —
/// `shrinkWrap: true` va `physics: NeverScrollableScrollPhysics()`.
class DocReadingView extends StatelessWidget {
  const DocReadingView({
    super.key,
    required this.blocks,
    this.spec = DocPageSpec.a4,
    this.controller,
    this.topPadding = 20,
    this.bottomPadding = 24,
    this.shrinkWrap = false,
    this.physics,
  });

  final List<DocBlock> blocks;

  /// Bloklar qaysi varaq uchun (chekinishlar shu matn ustuniga nisbatan).
  final DocPageSpec spec;
  final ScrollController? controller;
  final double topPadding;

  /// Pastdagi bo'sh joy (suzuvchi tugmalar ostida matn qolib ketmasin).
  final double bottomPadding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  static const fontSize = 17.0;
  static const lineHeight = 1.5;

  /// Planshetda ustun eni (o'qish qulay bo'lsin).
  static const maxColumn = 680.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final gutter = c.maxWidth < 360 ? 16.0 : 20.0;
        final side = math.max(gutter, (c.maxWidth - maxColumn) / 2);
        final r = _Reading(context, spec, math.max(120.0, c.maxWidth - 2 * side));
        return ListView.builder(
          controller: controller,
          // Ichki ro'yxat tashqi sahifaning asosiy surish boshqaruvchisini olmasin.
          primary: shrinkWrap ? false : null,
          shrinkWrap: shrinkWrap,
          physics: physics,
          padding: EdgeInsets.fromLTRB(side, topPadding, side, bottomPadding),
          itemCount: blocks.length,
          itemBuilder: (context, i) => r.block(blocks[i], first: i == 0),
        );
      },
    );
  }
}

class _Reading {
  _Reading(BuildContext context, this.spec, this.width)
    : cs = Theme.of(context).colorScheme,
      scaler = MediaQuery.textScalerOf(context),
      direction = Directionality.of(context),
      scale = MediaQuery.textScalerOf(context).scale(DocReadingView.fontSize) / DocReadingView.fontSize;

  final ColorScheme cs;
  final DocPageSpec spec;
  final double width;
  final TextScaler scaler;
  final TextDirection direction;

  /// Tizimdagi matn kattaligi (1 — oddiy).
  final double scale;

  /// Hujjat mm'i → ekran pikseli (matn ustuni ekran eniga teng).
  double get _pxPerMm => width / spec.contentWidthMm;

  /// Hujjat pt'i (oraliqlar) → ekran pikseli: shrift nisbati va matn kattaligi.
  double get _k => DocReadingView.fontSize / spec.baseFontPt * scale.clamp(1.0, 2.0);

  TextStyle _base(double factor) => TextStyle(
    fontFamily: DocPalette.serif,
    fontFamilyFallback: DocPalette.fallback,
    fontSize: DocReadingView.fontSize * factor,
    height: DocReadingView.lineHeight,
    color: cs.onSurface,
    leadingDistribution: TextLeadingDistribution.even,
  );

  TextStyle _style(DocRun r, double factor) => TextStyle(
    fontWeight: r.bold ? FontWeight.w700 : FontWeight.w400,
    fontStyle: r.italic ? FontStyle.italic : FontStyle.normal,
    fontSize: DocReadingView.fontSize * factor * r.sizeFactor.clamp(0.85, 1.4),
    decoration: r.underline ? TextDecoration.underline : null,
    color: r.placeholder ? DocPalette.readingField(cs) : null,
  );

  Widget block(DocBlock b, {required bool first}) => switch (b) {
    final DocParagraph p => _paragraph(p, width, first: first),
    final DocTable t => _table(t, first: first),
    DocPageBreak() => SizedBox(height: DocReadingView.fontSize * _k),
  };

  Widget _paragraph(DocParagraph p, double avail, {required bool first, double factor = 1}) {
    final top = first ? 0.0 : p.spaceBeforePt * _k;
    final bottom = p.spaceAfterPt * _k;
    final runs = p.runs.where((r) => r.text.isNotEmpty).toList();
    if (runs.isEmpty) {
      return SizedBox(height: top + bottom + DocReadingView.fontSize * factor * DocReadingView.lineHeight * scale);
    }
    final aside = p.leftIndentMm >= spec.contentWidthMm * 0.25;
    final left = aside ? 0.0 : math.min(math.max(0.0, p.leftIndentMm) * _pxPerMm, avail * 0.3);
    final right = aside ? 0.0 : math.min(math.max(0.0, p.rightIndentMm) * _pxPerMm, avail * 0.15);
    final indent = p.listMarker == null && p.firstLineIndentMm > 0
        ? math.min(p.firstLineIndentMm * _pxPerMm, 1.6 * DocReadingView.fontSize * factor) * math.min(scale, 1.5)
        : 0.0;
    final fields = <TextRange>[];
    final children = <InlineSpan>[];
    var at = 0;
    if (indent > 0) {
      children.add(WidgetSpan(child: SizedBox(width: indent, height: 1)));
      at = 1;
    }
    for (final r in runs) {
      children.add(TextSpan(text: r.text, style: _style(r, factor)));
      if (r.placeholder) fields.add(TextRange(start: at, end: at + r.text.length));
      at += r.text.length;
    }
    Widget text = DocText(
      span: TextSpan(style: _base(factor), children: children),
      fields: fields,
      textAlign: switch (p.align) {
        DocAlign.center => TextAlign.center,
        DocAlign.end when !aside => TextAlign.end,
        _ => TextAlign.start,
      },
      indent: indent,
      fieldFill: DocPalette.readingFieldFill(cs),
      fieldRule: DocPalette.readingFieldRule(cs),
    );
    final marker = p.listMarker?.trim() ?? '';
    if (marker.isNotEmpty) {
      text = Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(marker, style: _base(factor).merge(_style(runs.first, factor)).copyWith(color: cs.onSurface)),
          const SizedBox(width: 8),
          Expanded(child: text),
        ],
      );
    }
    if (aside) text = _aside(text);
    return Padding(padding: EdgeInsets.fromLTRB(left, top, right, bottom), child: text);
  }

  /// "Kimga/kimdan" bloki: keng joyda o'ngga suriladi, tor joyda yoki katta
  /// matnda — to'liq enda, chapida ingichka chiziq.
  Widget _aside(Widget child) {
    if (width / scale >= 300) {
      return Padding(
        padding: EdgeInsets.only(left: width * 0.2),
        child: child,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: cs.outlineVariant, width: 2)),
      ),
      child: Padding(padding: const EdgeInsets.only(left: 12), child: child),
    );
  }

  /// Katak matni. [stretch] — chegarali jadvalda: xatboshilar katak enida
  /// (o'rtaga va o'ngga tekislash ishlaydi); ko'rinmas jadvalda — o'z enida.
  Widget _cell(DocTableCell cell, double avail, {double factor = 1, bool stretch = false}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: stretch ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < cell.paragraphs.length; i++)
        _paragraph(cell.paragraphs[i], avail, first: i == 0, factor: factor),
    ],
  );

  /// Katakdagi eng uzun so'z eni (so'z o'rtasidan bo'linmasin).
  double _longestWord(DocTableCell cell, double factor) {
    var w = 0.0;
    for (final p in cell.paragraphs) {
      final runs = p.runs.where((r) => r.text.isNotEmpty);
      if (runs.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(
          style: _base(factor),
          children: [for (final r in runs) TextSpan(text: r.text, style: _style(r, factor))],
        ),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      w = math.max(w, painter.minIntrinsicWidth + (p.listMarker == null ? 0 : 3 * DocReadingView.fontSize * factor));
      painter.dispose();
    }
    return w;
  }

  Widget _table(DocTable t, {required bool first}) {
    final top = first ? 0.0 : t.spaceBeforePt * _k;
    final bottom = t.spaceAfterPt * _k;
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: t.borders ? _grid(t) : _plain(t),
    );
  }

  /// Ko'rinmas jadval: kataklar yonma-yon (chetlarga), sig'masa ostma-ost.
  Widget _plain(DocTable t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final row in t.rows)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final cell in row)
              if (cell.paragraphs.any((p) => p.text.trim().isNotEmpty))
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width),
                  child: _cell(cell, width),
                ),
          ],
        ),
    ],
  );

  /// Chegarali jadval: ustunlar hujjatdagi ulushda, lekin har ustun undagi eng
  /// uzun so'zdan tor emas (so'z bo'linmaydi) — kerak bo'lsa boshqa ustunlar
  /// toraytiriladi, joy baribir yetmasa jadval yonga suriladi.
  Widget _grid(DocTable t) {
    const factor = 0.9;
    const pad = EdgeInsets.symmetric(horizontal: 8, vertical: 6);
    final cols = math.max(1, t.columnCount);
    var fractions = t.columnWidths.length == cols ? [for (final w in t.columnWidths) math.max(0.0, w)] : <double>[];
    final sum = fractions.fold<double>(0, (a, b) => a + b);
    fractions = fractions.isEmpty || sum <= 0 ? List.filled(cols, 1 / cols) : [for (final f in fractions) f / sum];
    final floor = 48.0 * scale.clamp(1.0, 2.0);
    final need = List<double>.filled(cols, floor);
    for (final row in t.rows) {
      var col = 0;
      for (final cell in row) {
        if (col >= cols) break;
        final span = cell.gridSpan.clamp(1, cols - col);
        if (span == 1) need[col] = math.max(need[col], _longestWord(cell, factor) + pad.horizontal + 2);
        col += span;
      }
    }
    final widths = [for (var i = 0; i < cols; i++) math.max(fractions[i] * width, need[i])];
    final extra = widths.fold<double>(0, (a, b) => a + b) - width;
    if (extra > 0) {
      // Keng ustunlardan (so'zlariga tegmasdan) bo'shatiladi.
      final spare = [for (var i = 0; i < cols; i++) math.max(0.0, widths[i] - need[i])];
      final total = spare.fold<double>(0, (a, b) => a + b);
      if (total > 0) {
        final take = math.min(extra, total);
        for (var i = 0; i < cols; i++) {
          widths[i] -= take * spare[i] / total;
        }
      }
    }
    final tableWidth = widths.fold<double>(0, (a, b) => a + b);
    final edges = <double>[0];
    for (final w in widths) {
      edges.add(edges.last + w);
    }
    final side = BorderSide(color: cs.outline);
    final rows = <Widget>[];
    for (var r = 0; r < t.rows.length; r++) {
      final cells = <Widget>[];
      var col = 0;
      for (final cell in t.rows[r]) {
        if (col >= cols) break;
        final span = cell.gridSpan.clamp(1, cols - col);
        final w = edges[col + span] - edges[col];
        final last = col + span >= cols;
        cells.add(
          SizedBox(
            width: w,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: side,
                  top: cell.mergedAbove ? BorderSide.none : side,
                  right: last ? side : BorderSide.none,
                  bottom: r == t.rows.length - 1 ? side : BorderSide.none,
                ),
              ),
              child: Padding(
                padding: pad,
                child: _cell(cell, w - pad.horizontal, factor: factor, stretch: true),
              ),
            ),
          ),
        );
        col += span;
      }
      rows.add(
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells),
        ),
      );
    }
    final table = Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
    if (tableWidth <= width + 0.5) return table;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(width: tableWidth, child: table),
    );
  }
}
