import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

/// Bosh sahifadagidek: ekran eni [width], chetlardan 16 pt.
Future<void> _pump(WidgetTester tester, double width, String lang, double scale) async {
  tester.view.physicalSize = Size(width * 3, 300 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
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
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: Column(children: [HomeAiInput()]),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Ko'rinib turgan yo'riqnoma: matni, shrift o'lchami va u bir qatorga to'liq sig'dimi.
({String text, double? size, bool whole}) _shown(WidgetTester tester, List<String> variants) {
  final finder = find.descendant(
    of: find.byType(HomeAiInput),
    matching: find.byWidgetPredicate((w) => w is Text && variants.contains(w.data)),
  );
  final text = tester.widget<Text>(finder).data!;
  final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: finder, matching: find.byType(RichText)));
  return (text: text, size: paragraph.text.style?.fontSize, whole: !paragraph.didExceedMaxLines);
}

void main() {
  setUpAll(loadPreviewFonts);

  test('the variants come from the web text, longest first, one per line', () async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final v = HintFit.variants(l.homeAiHints);
      expect(v.length, greaterThanOrEqualTo(4), reason: lang);
      for (var i = 1; i < v.length; i++) {
        expect(v[i].length, lessThan(v[i - 1].length), reason: '$lang: "${v[i]}" after "${v[i - 1]}"');
      }
    }
    final uz = HintFit.variants((await AppLocalizations.delegate.load(const Locale('uz'))).homeAiHints);
    // Web (`lxClient.aiHero.ph`) — "to'g'ri mutaxassisni topadi" qismisiz (2026-11-18,
    // foydalanuvchi: "mutaxassis dema") va oxiridagi nuqtasiz — eng keng ekranlar uchun.
    expect(uz.first, "Vaziyatingizni oddiy so'zlar bilan yozing — Tezkor Himoya tushunadi va yechimga yo'naltiradi");
    expect(uz.last, 'Vaziyatni yozing…');
  });

  test('no variant promises a specialist (owner, 2026-11-18)', () async {
    for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      final parts = lang.split('_');
      final l = await AppLocalizations.delegate.load(
        Locale.fromSubtags(languageCode: parts.first, scriptCode: parts.length > 1 ? parts[1] : null),
      );
      for (final v in [...HintFit.variants(l.homeAiHints), ...HintFit.variants(l.aiAskHints)]) {
        expect(v.toLowerCase(), isNot(matches(RegExp('mutaxassis|мутахассис|специалист|specialist|юрист|lawyer'))));
      }
    }
  });

  testWidgets('the hint always fits one line whole (320–440 pt, uz/ru/en, text ×1 and ×1.3)', (tester) async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final variants = HintFit.variants(l.homeAiHints);
      for (final width in [320.0, 360.0, 375.0, 393.0, 402.0, 414.0, 430.0, 440.0]) {
        for (final scale in [1.0, 1.3]) {
          await _pump(tester, width, lang, scale);
          final hint = _shown(tester, variants);
          expect(hint.whole, isTrue, reason: '$lang $width ×$scale: "${hint.text}" must not be cut');
          expect(hint.size, anyOf(isNull, 16.0, HomeAiInput.minHintSize), reason: '$lang $width ×$scale');
        }
      }
    }
  });

  testWidgets('it is the longest variant that fits: a longer one would not, even at 14 pt', (tester) async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final variants = HintFit.variants(l.homeAiHints);
      for (final width in [320.0, 375.0, 393.0, 430.0, 744.0, 1024.0]) {
        await _pump(tester, width, lang, 1);
        final shown = _shown(tester, variants).text;
        final i = variants.indexOf(shown);
        if (i == 0) continue;
        // Bir pog'ona uzunrog'i 14 pt da (zichroq harf oralig'i bilan) ham maydonga sig'maydi.
        final theme = Theme.of(tester.element(find.byType(TextField)));
        final small = theme.textTheme.bodyLarge
            ?.merge(theme.inputDecorationTheme.hintStyle)
            .copyWith(fontSize: HintFit.minSize, letterSpacing: 0.1);
        final painter = TextPainter(
          text: TextSpan(text: variants[i - 1], style: small),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: width - 32 - 20 - (HomeAiInput.height + 4));
        expect(painter.didExceedMaxLines, isTrue, reason: '$lang $width: "${variants[i - 1]}" would fit');
        painter.dispose();
      }
    }
  });

  testWidgets('uz: which text shows on which phone (16 pt first, then 14 pt)', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final v = HintFit.variants(l.homeAiHints);
    final shown = <double, (String, double?)>{};
    for (final width in [320.0, 360.0, 375.0, 393.0, 402.0, 430.0, 440.0, 744.0, 1024.0]) {
      await _pump(tester, width, 'uz', 1);
      final h = _shown(tester, v);
      shown[width] = (h.text, h.size);
    }
    const plain = "Vaziyatingizni oddiy so'zlar bilan yozing";
    expect(shown[320], ('Vaziyatingizni yozing…', 16.0), reason: 'iPhone SE 1: the shortest, at 16 pt');
    expect(shown[360], ("Vaziyatni oddiy so'zlar bilan yozing", HomeAiInput.minHintSize));
    expect(shown[375], (plain, HomeAiInput.minHintSize));
    expect(shown[393], (plain, HomeAiInput.minHintSize), reason: 'iPhone 15/16');
    expect(shown[402], (plain, HomeAiInput.minHintSize), reason: 'iPhone 17');
    expect(shown[430], (plain, 16.0), reason: 'iPhone Pro Max — at full size');
    expect(shown[440], (plain, 16.0));
    expect(shown[744]!.$1, v.first, reason: 'iPad: the whole (shortened) web text');
    expect(shown[1024]!.$1, v.first);
  });
}
