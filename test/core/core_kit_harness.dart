// Core kit (2026-11-20: VerticalSteps, CapsuleFilterBar, QuoteBlock,
// InlineAction, ReasonSheet, CaseCountdown, TimeSheet; HeroPanel, GlassStats
// va Agenda 2026-11-21 da o'chirilgan) testlari uchun umumiy qobiq: haqiqiy shriftlar, til (5 yozuv),
// tema, tizim matni kattaligi va "Harakatni kamaytirish".
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Joylashuv matritsasi: ekran eni, tizim matni, til.
const kitWidths = [320.0, 393.0, 430.0];
const kitScales = [1.0, 1.3, 2.0];
const kitLangs = ['uz', 'uz_Cyrl', 'ru', 'en'];

Locale kitLocale(String lang) {
  final parts = lang.split('_');
  return parts.length > 1 ? Locale.fromSubtags(languageCode: parts.first, scriptCode: parts[1]) : Locale(parts.first);
}

AppLocalizations kitL10n(String lang) => lookupAppLocalizations(kitLocale(lang));

/// Namuna matn tilga qarab (kirill — o'zbekchadan avtomatik).
String kitText(String lang, {required String uz, required String ru, required String en}) => switch (lang) {
  'ru' => ru,
  'en' => en,
  'uz_Cyrl' => UzTranslit.latToCyr(uz),
  'uz_Latn' => UzTranslit.latToNew(uz),
  _ => uz,
};

/// [child] ilova temasi va tilida, [scale] matn kattaligida. [scroll] —
/// sahifa suriladi (uzun tarkib). [top] — status bar balandligi (xavfsiz hudud).
Future<void> pumpKit(
  WidgetTester tester,
  Widget child, {
  double width = 393,
  double height = 900,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool reduceMotion = false,
  bool scroll = true,
  double top = 0,
  EdgeInsets padding = const EdgeInsets.all(16),
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: top * 3);
  addTearDown(tester.view.reset);
  final locale = kitLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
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
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
        child: c!,
      ),
      home: Scaffold(
        body: scroll ? SingleChildScrollView(padding: padding, child: child) : Padding(padding: padding, child: child),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Daraxt yopiladi: taymerlar (sanoq, daqiqa, jonli nuqta) to'xtaydi.
Future<void> closeKit(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…" yoki qator chegarasi), so'z o'rtasidan
/// bo'linmagan va hech narsa toshmagan. Matn maydonlari (yorliq, izoh) —
/// alohida qoidada, bu yerda o'tkaziladi.
void expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Matnning chizilgan qismi (qatorlar birlashmasi) ekran koordinatalarida.
Rect inkRectOf(WidgetTester tester, Finder text) {
  final p = tester.renderObject<RenderParagraph>(text);
  final plain = p.text.toPlainText();
  final boxes = p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: plain.length));
  var r = boxes.first.toRect();
  for (final b in boxes.skip(1)) {
    r = r.expandToInclude(b.toRect());
  }
  return MatrixUtils.transformRect(p.getTransformTo(null), r);
}
