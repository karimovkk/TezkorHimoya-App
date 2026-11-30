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

import '../../../test_preview/preview_harness.dart' show previewLocale;

// "Fayllar" va "Hujjat shablonlari" vidjet va joylashuv testlari uchun
// umumiy qobiq: ilova temasi va tili, tizim matni kattaligi, soxta API
// (tarmoq yo'q). Joylashuv testlari haqiqiy shriftlar bilan
// (`loadPreviewFonts`) — hech narsa "…" bilan kesilmaydi, so'z o'rtasidan
// bo'linmaydi va toshmaydi.

/// O'lchamlar, tillar va matn kattaliklari matritsasi.
const wsWidths = [320.0, 375.0, 393.0, 430.0];
const wsLangs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const wsScales = [1.0, 1.3, 2.0];

/// [screen] ni ilova temasi va tilida ochadi.
Future<void> pumpWsScreen(
  WidgetTester tester,
  Widget screen, {
  required List<Override> overrides,
  double width = 393,
  double height = 1000,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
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
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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
        home: screen,
      ),
    ),
  );
  await wsFrames(tester, 8);
}

/// Skelet to'lqini va animatsiyalar tugamaydi — pumpAndSettle o'rniga kadrlar.
Future<void> wsFrames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Daraxt yopiladi (provayderlar va taymerlar to'xtaydi).
Future<void> closeWsScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…"), so'z o'rtasidan bo'linmagan va hech narsa
/// toshmagan. Matn maydonlari (yorliq va kiritilgan matn) — alohida.
void expectWsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  final editable = find.descendant(of: find.byType(EditableText), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e) || editable.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    // Ko'rinmas bo'linish joyi (U+200B) bor nomlar shu joydan to'g'ri o'raladi,
    // lekin `minIntrinsicWidth` uni hisobga olmaydi — bo'laklar alohida o'lchanadi.
    final widest = text.contains('\u200B')
        ? _longestPart(text, p.text.style, p.textScaler)
        : p.getMinIntrinsicWidth(double.infinity);
    expect(widest, lessThanOrEqualTo(p.size.width + 0.5), reason: '$where: "$text" splits a word');
  }
}

double _longestPart(String text, TextStyle? style, TextScaler scaler) {
  final painter = TextPainter(textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1);
  var max = 0.0;
  for (final part in text.split(RegExp('[\\s\u200B]+'))) {
    if (part.isEmpty) continue;
    painter
      ..text = TextSpan(text: part, style: style)
      ..layout();
    if (painter.width > max) max = painter.width;
  }
  painter.dispose();
  return max;
}

/// Bosiladigan joylar ≥ 48 pt (tugmalar ≥ 44 pt ko'rinadi, theme 48 pt teginish beradi).
void expectWsTargets(WidgetTester tester, String where) {
  for (final type in [FilledButton, OutlinedButton, TextButton, IconButton]) {
    for (final e in find.byType(type).evaluate()) {
      final box = e.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(44), reason: '$where: $type is ${box.size.height} pt tall');
    }
  }
}
