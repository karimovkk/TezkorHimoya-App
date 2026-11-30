import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

// Chiziqchali uzun so'z (ruscha "Экспресс-видеоконсультация"): sig'masa
// chiziqchadan keyin bo'linadi — butun nom kichrayib ketmaydi; keyin FitText.

const _express = 'Экспресс-видеоконсультация';
const _style = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

/// Ilova temasi va shriftida [width] enli joyda.
Future<void> _pump(WidgetTester tester, Widget child, {required double width, double scale = 1}) async {
  tester.view.physicalSize = const Size(430 * 3, 400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(430, 400), textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

/// [s] ning bir qatordagi eni (ilova shrifti, [scale] matn kattaligi).
double _width(WidgetTester tester, String s, {double scale = 1}) {
  final style = DefaultTextStyle.of(tester.element(find.byType(HyphenWrapText))).style.merge(_style);
  final p = TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.linear(scale),
    maxLines: 1,
  )..layout();
  final w = p.width;
  p.dispose();
  return w;
}

Text _text(WidgetTester tester) => tester.widget<Text>(find.byType(Text));

void main() {
  setUpAll(loadPreviewFonts);

  group('breakHyphens', () {
    String run(String s, double maxWidth) => HyphenWrapText.breakHyphens(
      s,
      _style,
      scaler: TextScaler.noScaling,
      direction: TextDirection.ltr,
      maxWidth: maxWidth,
    );

    test('text without a hyphen, a fitting word or no width: unchanged', () {
      expect(run('Advokat bilan videokonsultatsiya', 40), 'Advokat bilan videokonsultatsiya');
      expect(run(_express, 10000), _express);
      expect(run(_express, double.infinity), _express);
      expect(run(_express, 0), _express);
    });

    test('a word too wide is broken after its hyphen; the other words and spaces stay', () {
      expect(run(_express, 120), 'Экспресс-\nвидеоконсультация');
      expect(run('Shoshilinch $_express  bor', 120), 'Shoshilinch Экспресс-\nвидеоконсультация  bor');
    });

    test('pieces that fit together stay on one line (greedy)', () {
      final painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);
      double w(String s) {
        painter
          ..text = TextSpan(text: s, style: _style)
          ..layout();
        return painter.width;
      }

      const word = 'uch-tomonlama-kelishuvnoma';
      // "uch-tomonlama-" sig'adi, butun so'z sig'maydi.
      final room = (w('uch-tomonlama-') + w(word)) / 2;
      expect(run(word, room), 'uch-tomonlama-\nkelishuvnoma');
      // Juda tor joy — har chiziqchadan keyin.
      expect(run(word, w('uch-') + 1), 'uch-\ntomonlama-\nkelishuvnoma');
      painter.dispose();
    });

    test('edge hyphens and double hyphens are not break points', () {
      for (final s in ['-videokonsultatsiya', 'videokonsultatsiya-', 'video--konsultatsiya']) {
        expect(run(s, 30), s);
      }
    });
  });

  testWidgets('narrow: breaks after the hyphen and keeps the full size (FitText alone would shrink it)', (
    tester,
  ) async {
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: 10);
    final room = (_width(tester, _express) + _width(tester, 'видеоконсультация')) / 2;
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: room);
    expect(_text(tester).data, 'Экспресс-\nвидеоконсультация');
    expect(_text(tester).style?.fontSize, 16);
    final p = tester.renderObject<RenderParagraph>(find.byType(RichText));
    expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5));

    await _pump(tester, const FitText(_express, style: _style), width: room);
    expect(_text(tester).style!.fontSize, lessThan(16), reason: 'FitText shrinks the unbroken word');
  });

  testWidgets('very narrow: broken first, then shrunk only as much as the longest piece needs', (tester) async {
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: 10);
    final piece = _width(tester, 'видеоконсультация');
    final room = piece * 0.8;
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: room);
    final wrapped = _text(tester).style!.fontSize!;
    expect(_text(tester).data, 'Экспресс-\nвидеоконсультация');
    expect(wrapped, lessThan(16));
    expect(tester.takeException(), isNull);
    final p = tester.renderObject<RenderParagraph>(find.byType(RichText));
    expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: 'no word split');

    await _pump(tester, const FitText(_express, style: _style), width: room);
    expect(_text(tester).style!.fontSize, lessThan(wrapped), reason: 'FitText alone shrinks further');
  });

  testWidgets('large text (×2): the break is measured at the scaled size', (tester) async {
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: 10, scale: 2);
    final room = _width(tester, _express, scale: 2) * 0.9;
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: room, scale: 2);
    expect(_text(tester).data, 'Экспресс-\nвидеоконсультация');
    expect(_text(tester).style?.fontSize, 16);
  });

  testWidgets('wide enough or no hyphen: a plain FitText (same text and size)', (tester) async {
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: 400);
    expect(_text(tester).data, _express);
    expect(_text(tester).semanticsLabel, isNull);
    expect(_text(tester).style?.fontSize, 16);

    await _pump(tester, const HyphenWrapText('Videokonsultatsiyalar', style: _style), width: 60);
    final ours = _text(tester).style!.fontSize;
    await _pump(tester, const FitText('Videokonsultatsiyalar', style: _style), width: 60);
    expect(_text(tester).style!.fontSize, ours);
  });

  testWidgets('screen readers read the original name, without the inserted break', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const HyphenWrapText(_express, style: _style), width: 120);
    expect(_text(tester).data, contains('\n'));
    expect(tester.getSemantics(find.byType(Text)).label, _express);
    handle.dispose();
  });
}
