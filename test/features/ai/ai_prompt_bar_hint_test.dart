import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

/// AI sahifasidagidek: "tungi" tema, ekran eni [width], chetlardan 16 pt.
Future<void> _pump(WidgetTester tester, double width, String lang, double scale) async {
  tester.view.physicalSize = Size(width * 3, 300 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.aiNight(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(lang),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [AiPromptBar(onSubmit: (_) {})]),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

({String text, double? size, bool whole}) _shown(WidgetTester tester, List<String> variants) {
  final finder = find.descendant(
    of: find.byType(AiPromptBar),
    matching: find.byWidgetPredicate((w) => w is Text && variants.contains(w.data)),
  );
  final text = tester.widget<Text>(finder).data!;
  final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: finder, matching: find.byType(RichText)));
  return (text: text, size: paragraph.text.style?.fontSize, whole: !paragraph.didExceedMaxLines);
}

void main() {
  setUpAll(loadPreviewFonts);

  test('the AI page offers the same variants as the home field', () async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      expect(HintFit.variants(l.aiAskHints), HintFit.variants(l.homeAiHints), reason: lang);
    }
  });

  testWidgets('the hint is one of the variants and always fits one line whole', (tester) async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final variants = HintFit.variants(l.aiAskHints);
      for (final width in [320.0, 360.0, 375.0, 393.0, 430.0, 440.0]) {
        for (final scale in [1.0, 1.3]) {
          await _pump(tester, width, lang, scale);
          final hint = _shown(tester, variants);
          expect(hint.whole, isTrue, reason: '$lang $width ×$scale: "${hint.text}" must not be cut');
          expect(hint.size, anyOf(16.0, HintFit.minSize), reason: '$lang $width ×$scale');
        }
      }
    }
  });

  testWidgets('uz: a narrower field (send button, AI mark) than on Home gets a shorter variant', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final variants = HintFit.variants(l.aiAskHints);
    final shown = <double, (String, double?)>{};
    for (final width in [320.0, 393.0, 430.0]) {
      await _pump(tester, width, 'uz', 1);
      final h = _shown(tester, variants);
      shown[width] = (h.text, h.size);
    }
    expect(shown[320], ('Vaziyatingizni yozing…', HintFit.minSize));
    expect(shown[393], ("Vaziyatni oddiy so'zlar bilan yozing", HintFit.minSize));
    expect(shown[430], ("Vaziyatingizni oddiy so'zlar bilan yozing", HintFit.minSize));
  });

  testWidgets('the hint keeps its dim night colour at the smaller size too', (tester) async {
    await _pump(tester, 393, 'uz', 1);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final finder = find.descendant(
      of: find.byType(AiPromptBar),
      matching: find.byWidgetPredicate((w) => w is Text && HintFit.variants(l.aiAskHints).contains(w.data)),
    );
    final style = tester.renderObject<RenderParagraph>(find.descendant(of: finder, matching: find.byType(RichText)));
    final on = AppTheme.aiNight().colorScheme.onPrimary;
    expect(style.text.style?.color, on.withValues(alpha: 0.5));
  });
}
