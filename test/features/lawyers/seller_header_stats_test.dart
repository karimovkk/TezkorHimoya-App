import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_about_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_card.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_header.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Mutaxassis profilidagi raqamlar (GM, 2026-11-23, B4): "Yil advokatlik staji" emas —
// "7 yil · Advokatlik tajribasi"; "Ish" — "Yuritgan ishlari" (`total_cases`), yonida
// "Bajargan buyurtmalari" (`completed_orders`). Haqiqiy shriftlar bilan 320–430 pt ×
// uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2: nom so'z o'rtasidan bo'linmaydi, "…" yo'q,
// sig'masa kataklar ustma-ust.

/// Skrinshotdagi advokat: 7 yil, 47 ish, 85 %, Tezkor Himoya'da 0 ta buyurtma.
MarketSeller _seller({String type = 'advokat', num priorYears = 3}) => MarketSeller.fromJson({
  'user_id': 'u-gm',
  'lawyer_name': 'Javlonbek Ergashev',
  'seller_type': type,
  'lexgo_verified': true,
  'region': 'tashkent',
  'district': 'Yunusobod tumani',
  'rating_status': 'unrated',
  'experience_years': 7,
  'advocate_active_experience_years': type == 'advokat' ? 7 : null,
  'lawyer_experience_years': priorYears,
  'total_cases': 47,
  'success_rate': 85,
  'completed_orders': 0,
  'online_now': true,
  'bio': 'Bio.',
});

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 375,
  String lang = 'uz',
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
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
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
      // Profil sahifasidagidek: 16 pt chekinish.
      home: Scaffold(
        body: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), child: child),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
  return lookupAppLocalizations(locale);
}

/// Matn to'liq ko'rinadi: qator chegarasidan oshmagan va hech bir so'z o'z
/// paragrafining enidan keng emas (aks holda Flutter so'zni o'rtasidan bo'ladi).
void _expectWhole(WidgetTester tester, Finder text, String why) {
  final p = tester.renderObject<RenderParagraph>(text);
  final plain = p.text.toPlainText();
  expect(p.didExceedMaxLines, isFalse, reason: '$why: "$plain" is cut');
  for (final word in plain.split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: p.text.style),
      textDirection: TextDirection.ltr,
      textScaler: p.textScaler,
    )..layout();
    expect(painter.width, lessThanOrEqualTo(p.size.width + 0.5), reason: '$why: "$word" is broken in "$plain"');
    painter.dispose();
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('advocate: "7 years · Advocacy experience", cases handled, success, orders completed', (tester) async {
    final l = await _pump(tester, SellerHeader(seller: _seller()));
    expect(find.text(l.lawyersStatYears(7)), findsOneWidget);
    expect(find.text('7 yil'), findsOneWidget);
    expect(find.text('Advokatlik tajribasi'), findsOneWidget);
    expect(find.text('Yuritgan ishlari'), findsOneWidget);
    expect(find.text('Muvaffaqiyatli ishlari'), findsOneWidget);
    expect(find.text('Bajargan buyurtmalari'), findsOneWidget);
    expect(find.text('47'), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    // "staj" (ruscha so'z) va yolg'iz "Ish" yo'q.
    expect(find.textContaining('staj'), findsNothing);
    expect(find.text('Ish'), findsNothing);
    // iPhone 11 Pro, matn ×1: 2 × 2 (ikki katak yonma-yon).
    final years = tester.getTopLeft(find.text('Advokatlik tajribasi'));
    final cases = tester.getTopLeft(find.text('Yuritgan ishlari'));
    expect(years.dy, cases.dy);
    expect(cases.dx, greaterThan(years.dx + 100));
  });

  testWidgets('lawyer (yurist): "Experience" label; plurals in ru and en', (tester) async {
    var l = await _pump(tester, SellerHeader(seller: _seller(type: 'yurist')));
    expect(find.text(l.lawyersStatExperience), findsOneWidget);
    expect(find.text(l.lawyersStatAdvocacy), findsNothing);
    l = await _pump(tester, SellerHeader(seller: _seller()), lang: 'ru');
    expect(find.text('7 лет'), findsOneWidget);
    expect(l.lawyersStatYears(1), '1 год');
    expect(l.lawyersStatYears(3), '3 года');
    l = await _pump(tester, SellerHeader(seller: _seller()), lang: 'en');
    expect(find.text('7 years'), findsOneWidget);
    expect(l.lawyersStatYears(1), '1 year');
  });

  testWidgets('about: experience before advocacy in years; list card: "7 yillik tajriba"', (tester) async {
    final l = await _pump(
      tester,
      Column(
        children: [
          SellerAboutSection(seller: _seller()),
          SellerCard(seller: _seller()),
        ],
      ),
    );
    expect(find.text(l.lawyersStatPrior), findsOneWidget);
    expect(find.text('3 yil'), findsOneWidget);
    expect(find.text('7 yillik tajriba'), findsOneWidget);
  });

  for (final width in [320.0, 375.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('stats: nothing cut or broken ($width pt, $lang, text ×$scale)', (tester) async {
          final l = await _pump(
            tester,
            SellerHeader(seller: _seller()),
            width: width,
            lang: lang,
            scale: scale,
          );
          final what = '$width $lang ×$scale';
          expect(tester.takeException(), isNull, reason: '$what: layout error (overflow?)');
          for (final text in [
            l.lawyersStatYears(7),
            l.lawyersStatAdvocacy,
            '47',
            l.lawyersStatCases,
            '85%',
            l.lawyersStatSuccess,
            '0',
            l.lawyersStatCompleted,
          ]) {
            final f = find.text(text);
            expect(f, findsOneWidget, reason: '$what: $text');
            _expectWhole(tester, f, what);
          }
          final years = tester.getTopLeft(find.text(l.lawyersStatAdvocacy));
          final cases = tester.getTopLeft(find.text(l.lawyersStatCases));
          if (width == 375 && lang == 'uz') {
            if (scale == 1) {
              expect(cases.dy, years.dy, reason: '$what: 2 × 2');
            } else if (scale == 2) {
              // Katta matnda kataklar ustma-ust (so'z bo'linmasin).
              expect(cases.dx, years.dx, reason: '$what: one column');
              expect(cases.dy, greaterThan(years.dy), reason: '$what: one column');
            }
          }
        });
      }
    }
  }
}
