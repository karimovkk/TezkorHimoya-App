import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/duty_services.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/lawyers_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Xizmatlar tabi: "Tezkor navbatchi advokat"ning 6 ta xizmat kartasi (2026-11-21 v3) haqiqiy shriftlar
// bilan — 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3: nom va ko'k "Navbatchi advokat" yozuvi
// kesilmaydi ("…" yo'q), hech narsa toshmaydi, kartalar bir xil balandlikda.

List<Override> _overrides() => [...basePreviewOverrides(), ...lawyersPreviewOverrides()];

Future<AppLocalizations> _pump(
  WidgetTester tester, {
  required double width,
  required String lang,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: _overrides(),
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const LawyersScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return lookupAppLocalizations(locale);
}

void main() {
  setUpAll(loadPreviewFonts);

  test('a long Cyrillic compound breaks after its hyphen; short ones and Latin stay', () {
    expect(DutyService.breakCompound('Экспресс-видеоконсультация'), 'Экспресс-\nвидеоконсультация');
    expect(DutyService.breakCompound('Road-accident consultation'), 'Road-accident consultation');
    expect(DutyService.breakCompound('Уй-жой ва мулк'), 'Уй-жой ва мулк');
    expect(DutyService.breakCompound('Второе мнение — один адвокат'), 'Второе мнение — один адвокат');
  });

  for (final width in [320.0, 375.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('six duty cards: nothing cut, equal cards ($width pt, $lang, text ×$scale)', (tester) async {
          final l = await _pump(tester, width: width, lang: lang, scale: scale);
          final what = '$width $lang ×$scale';
          expect(tester.takeException(), isNull, reason: '$what: layout error (overflow?)');
          final heights = <String>{};
          for (final s in DutyService.values) {
            final card = find.byKey(ValueKey('duty-${s.name}'));
            expect(card, findsOneWidget, reason: '$what: ${s.name}');
            heights.add(tester.getSize(card).height.toStringAsFixed(1));
            final caption = find.descendant(of: card, matching: find.text(l.urgentDutyMark));
            expect(caption, findsOneWidget, reason: '$what: ${s.name} caption');
            for (final p in tester.renderObjectList<RenderParagraph>(
              find.descendant(of: card, matching: find.byType(RichText)),
            )) {
              expect(p.didExceedMaxLines, isFalse, reason: '$what: "${p.text.toPlainText()}" is cut');
            }
          }
          expect(heights, hasLength(1), reason: '$what: equal cards');
        });
      }
    }
  }
}
