import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// "O'qish" rejimidagi xatboshi: matn va to'ldiriladigan joylar varaqdagidek
/// yumaloq "chip" bo'lib (fon va ingichka chiziq) chiziladi. [indent] —
/// birinchi qator chekinishi: [span] shu holda bitta [WidgetSpan] bilan
/// boshlanadi (o'lchami — [indent]), [fields] oraliqlari uni hisobga oladi.
/// So'z o'rtasidan bo'linmaydi: eng uzun so'z sig'masa (tor ekran, katta
/// matn) shrift shu so'z sig'guncha kichrayadi (eng kami — yarmi).
/// Ekran o'quvchiga matn (chekinish belgisisiz) beriladi.
class DocText extends LeafRenderObjectWidget {
  const DocText({
    super.key,
    required this.span,
    this.fields = const [],
    this.textAlign = TextAlign.start,
    this.indent = 0,
    required this.fieldFill,
    required this.fieldRule,
  });

  final InlineSpan span;
  final List<TextRange> fields;
  final TextAlign textAlign;
  final double indent;
  final Color fieldFill;
  final Color fieldRule;

  @override
  RenderDocText createRenderObject(BuildContext context) => RenderDocText(
    span: span,
    fields: fields,
    textAlign: textAlign,
    indent: indent,
    fieldFill: fieldFill,
    fieldRule: fieldRule,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderDocText renderObject) {
    renderObject
      ..span = span
      ..fields = fields
      ..textAlign = textAlign
      ..indent = indent
      ..fieldFill = fieldFill
      ..fieldRule = fieldRule
      ..textDirection = Directionality.of(context)
      ..textScaler = MediaQuery.textScalerOf(context);
  }
}

class RenderDocText extends RenderBox {
  RenderDocText({
    required InlineSpan span,
    required this._fields,
    required TextAlign textAlign,
    required this._indent,
    required this._fieldFill,
    required this._fieldRule,
    required TextDirection textDirection,
    required TextScaler textScaler,
  }) : _scaler = textScaler,
       _painter = TextPainter(text: span, textAlign: textAlign, textDirection: textDirection, textScaler: textScaler);

  final TextPainter _painter;

  InlineSpan get span => _painter.text!;
  set span(InlineSpan v) {
    final cmp = _painter.text!.compareTo(v);
    if (cmp == RenderComparison.identical) return;
    _painter.text = v;
    if (cmp.index >= RenderComparison.layout.index) {
      markNeedsLayout();
    } else {
      markNeedsPaint();
    }
    markNeedsSemanticsUpdate();
  }

  List<TextRange> _fields;
  set fields(List<TextRange> v) {
    if (listEquals(v, _fields)) return;
    _fields = v;
    markNeedsPaint();
  }

  set textAlign(TextAlign v) {
    if (_painter.textAlign == v) return;
    _painter.textAlign = v;
    markNeedsLayout();
  }

  double _indent;
  set indent(double v) {
    if (_indent == v) return;
    _indent = v;
    markNeedsLayout();
  }

  Color _fieldFill;
  set fieldFill(Color v) {
    if (_fieldFill == v) return;
    _fieldFill = v;
    markNeedsPaint();
  }

  Color _fieldRule;
  set fieldRule(Color v) {
    if (_fieldRule == v) return;
    _fieldRule = v;
    markNeedsPaint();
  }

  set textDirection(TextDirection v) {
    if (_painter.textDirection == v) return;
    _painter.textDirection = v;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  TextScaler _scaler;
  set textScaler(TextScaler v) {
    if (_scaler == v) return;
    _scaler = v;
    markNeedsLayout();
  }

  /// Eng kichik shrift ulushi (eng uzun so'z sig'magan holda).
  static const _minFit = 0.5;

  /// Matn kattaligi nisbatini olish uchun tayanch shrift o'lchami.
  static const _reference = 17.0;

  void _layoutText({double minWidth = 0, double maxWidth = double.infinity}) {
    if (_indent > 0) {
      _painter.setPlaceholderDimensions([
        PlaceholderDimensions(size: Size(_indent, 1), alignment: ui.PlaceholderAlignment.bottom),
      ]);
    }
    _painter
      ..textScaler = _scaler
      ..layout(minWidth: minWidth, maxWidth: maxWidth);
    if (!maxWidth.isFinite || _painter.minIntrinsicWidth <= maxWidth + 0.5) return;
    // Eng uzun so'z sig'masin — so'z bo'linmasin: shrift kichrayadi.
    final base = _scaler.scale(_reference) / _reference;
    var k = maxWidth / _painter.minIntrinsicWidth;
    for (var pass = 0; pass < 4; pass++) {
      final f = math.max(_minFit, k);
      _painter
        ..textScaler = TextScaler.linear(base * f)
        ..layout(minWidth: minWidth, maxWidth: maxWidth);
      if (f <= _minFit || _painter.minIntrinsicWidth <= maxWidth + 0.5) return;
      k = f * maxWidth / _painter.minIntrinsicWidth * 0.99;
    }
  }

  /// Joriy enda eng uzun so'z eni (testlar: so'z bo'linmaganini tekshirish).
  @visibleForTesting
  double get debugLongestWord {
    _layoutText(minWidth: size.width, maxWidth: size.width);
    return _painter.minIntrinsicWidth;
  }

  /// Qat'iy en berilsa — o'sha; aks holda eng uzun qator (keng joyda) yoki joy eni.
  double _widthFor(BoxConstraints c) {
    if (c.hasTightWidth) return c.maxWidth;
    _layoutText();
    final natural = _painter.maxIntrinsicWidth;
    return math.max(c.minWidth, c.maxWidth.isFinite ? math.min(c.maxWidth, natural) : natural);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    _layoutText();
    return _painter.minIntrinsicWidth;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    _layoutText();
    return _painter.maxIntrinsicWidth;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    _layoutText(maxWidth: width.isFinite ? width : double.infinity);
    return _painter.height;
  }

  @override
  double computeMaxIntrinsicHeight(double width) => computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final w = _widthFor(constraints);
    _layoutText(minWidth: w, maxWidth: w);
    return constraints.constrain(Size(w, _painter.height));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    _layoutText(minWidth: size.width, maxWidth: size.width);
    return _painter.computeDistanceToActualBaseline(baseline);
  }

  @override
  void performLayout() {
    final w = _widthFor(constraints);
    _layoutText(minWidth: w, maxWidth: w);
    size = constraints.constrain(Size(w, _painter.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // O'lchovlar (intrinsic) painter holatini o'zgartirgan bo'lishi mumkin —
    // chizishdan oldin shu o'lchamda qayta joylanadi (RenderParagraph kabi).
    _layoutText(minWidth: size.width, maxWidth: size.width);
    final canvas = context.canvas;
    if (_fields.isNotEmpty) {
      final fill = Paint()..color = _fieldFill;
      final rule = Paint()
        ..color = _fieldRule
        ..strokeWidth = 1;
      for (final r in _fields) {
        for (final b in _painter.getBoxesForSelection(TextSelection(baseOffset: r.start, extentOffset: r.end))) {
          final rect = b.toRect().shift(offset);
          final box = Rect.fromLTRB(rect.left - 2, rect.top, rect.right + 2, rect.bottom + 1);
          canvas
            ..drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), fill)
            ..drawLine(box.bottomLeft + const Offset(2, 0), box.bottomRight - const Offset(2, 0), rule);
        }
      }
    }
    _painter.paint(canvas, offset);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..label = span.toPlainText(includePlaceholders: false, includeSemanticsLabels: true).trim()
      ..textDirection = _painter.textDirection;
  }

  @override
  void dispose() {
    _painter.dispose();
    super.dispose();
  }
}
