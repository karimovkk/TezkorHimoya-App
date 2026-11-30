import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/widgets/recording_tile.dart';

import '../../../test_preview/fakes/recording_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Uchrashuv yozuvlari" haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en × matn ×1 / ×1,3 / ×2, yorug' va qorong'i: hech narsa kesilmaydi,
// so'z bo'linmaydi, yolg'iz "·" qolmaydi; "Tinglash" va oynadagi tugmalar ≥ 48 pt.

void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
    if (text.contains('·')) {
      final painter = TextPainter(
        text: p.text,
        textDirection: p.textDirection,
        textScaler: p.textScaler,
        textAlign: p.textAlign,
      )..layout(maxWidth: p.size.width);
      for (final line in painter.computeLineMetrics()) {
        final pos = painter.getPositionForOffset(Offset(1, line.baseline - line.ascent / 2));
        final b = painter.getLineBoundary(pos);
        final s = text.substring(b.start, b.end).trim();
        expect(s.startsWith('·') || s.endsWith('·'), isFalse, reason: '$where: "$text" leaves a lone "·"');
      }
      painter.dispose();
    }
  }
}

void _expectTargets(WidgetTester tester, String where) {
  for (final e in find.byType(WideButton).evaluate()) {
    final box = e.renderObject! as RenderBox;
    if (!box.attached || !box.hasSize) continue;
    expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: a button is lower than 48 pt');
  }
  for (final e in find.byType(Tooltip).evaluate()) {
    final box = e.renderObject! as RenderBox;
    if (!box.hasSize) continue;
    expect(box.size.shortestSide, greaterThanOrEqualTo(48), reason: '$where: play');
  }
}

Future<void> _pump(
  WidgetTester tester,
  MemRecordingsStore store, {
  required double width,
  required String lang,
  required double scale,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width, 1400 * scale + 1200) * 3;
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      overrides: recordingsOverrides(store),
      child: MaterialApp(
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: const RecordingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => RecordingsScreen.debugClock = () => recPreviewNow);
  tearDown(() => RecordingsScreen.debugClock = null);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('recordings: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          addTearDown(tester.view.reset);
          await _pump(tester, MemRecordingsStore(recSamples()), width: width, lang: lang, scale: scale);
          expect(find.byType(RecordingTile), findsNWidgets(5));
          _expectWhole(tester, 'list');
          _expectTargets(tester, 'list');
          // Amallar va o'chirish oynasi.
          await tester.tap(find.byType(RecordingTile).first);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'actions');
          final l = AppLocalizations.of(tester.element(find.byType(RecordingsScreen)));
          await tester.tap(find.text(l.recordingsDelete).last);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'delete sheet');
          _expectTargets(tester, 'delete sheet');
          await _pump(tester, MemRecordingsStore(const []), width: width, lang: lang, scale: scale, dark: true);
          _expectWhole(tester, 'empty');
        });
      }
    }
  }
}
