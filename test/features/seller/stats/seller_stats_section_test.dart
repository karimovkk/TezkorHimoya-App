// "Natijalarim" (advokat bosh sahifasining eng pasti) haqiqiy shriftlar bilan:
// to'rt holat (ma'lumot, bo'sh, yuklanmoqda, xato), reyting holatlari,
// "500+", o'nlik belgisi, ekran o'quvchi jumlalari, fonsiz ko'k glif, faqat
// o'qish uchun kartalar, tinch turganda kadr yo'q; 320–430 pt × uz / uz_Cyrl /
// ru / en × tizim matni ×1 / ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z
// bo'linmaydi, toshmaydi; tor joyda kartalar ustma-ust. Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderCustomPaint, RenderParagraph;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/sparkline.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'seller_stats_fixtures.dart';

const _capped = SellerStats(
  clients: SellerStatsCount(value: 412, series: [300, 318, 330, 352, 370, 388, 401, 412], recent: 112),
  orders: SellerStatsCount(value: 1250, series: [31, 28, 40, 36, 44, 39, 47, 52], recent: 317),
  rating: SellerStatsRating.rated(4.5, reviews: 380),
  capped: true,
);

Future<AppLocalizations> _pump(
  WidgetTester tester,
  AsyncValue<SellerStats> stats, {
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool still = false,
  VoidCallback? onRetry,
  ValueChanged<SellerResultsTab>? onOpen,
}) async {
  tester.view.physicalSize = Size(width * 3, 1400 * 3);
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
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: still, accessibleNavigation: false),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [SellerStatsSection(stats: stats, onRetry: onRetry ?? () {}, onOpen: onOpen)],
        ),
      ),
    ),
  );
  await tester.pump();
  return AppLocalizations.of(tester.element(find.byType(SellerStatsSection)));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, "…" yo'q va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

Finder _card(String id) => find.byKey(ValueKey('seller-stats-$id'));

List<IconData?> _stars(WidgetTester tester) => [
  for (final i in tester.widgetList<Icon>(find.descendant(of: _card('rating'), matching: find.byType(Icon)))) i.icon,
];

List<SparkShape> _lines(WidgetTester tester) => [
  for (final e in find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint)).evaluate())
    SparklinePainter.shapeOf(((e.renderObject! as RenderCustomPaint).painter! as SparklinePainter).values),
];

void main() {
  setUpAll(loadPreviewFonts);

  group('states', () {
    testWidgets('data: three read-only cards — label, big number, trend; brand-blue glyphs without background', (
      tester,
    ) async {
      final l = await _pump(tester, const AsyncData(statsSample));
      expect(find.text(l.sellerStatsTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-stats-columns')), findsOneWidget);
      for (final (id, label, value) in [
        ('clients', l.sellerStatsClients, '24'),
        ('orders', l.sellerStatsOrders, '38'),
        ('rating', l.sellerStatsRating, '4,8'),
      ]) {
        expect(
          find.descendant(of: _card(id), matching: find.text(label)),
          findsOneWidget,
          reason: id,
        );
        expect(
          find.descendant(of: _card(id), matching: find.text(value)),
          findsOneWidget,
          reason: id,
        );
        // [onOpen] berilmasa — bosiladigan joy yo'q (bosh sahifa uni beradi).
        expect(
          find.descendant(of: _card(id), matching: find.byType(InkWell)),
          findsNothing,
          reason: id,
        );
        final glyph = tester.widget<Image>(find.descendant(of: _card(id), matching: find.byType(Image)));
        expect(glyph.color, AppTheme.light().colorScheme.primary, reason: '$id: one brand blue');
        expect(glyph.colorBlendMode, BlendMode.srcIn);
      }
      expect(_lines(tester), [SparkShape.curve, SparkShape.curve]);
      expect(_stars(tester), List.filled(5, AppIcons.starFill));
      _expectWhole(tester, 'data');
    });

    // 2026-11-21 (egasi): "Natijalarim kartalari ustiga bosilganda ichiga kirishi kerak".
    testWidgets('tap a card: its tab of the results page opens — the whole card, ≥ 48 pt, a button', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = <SellerResultsTab>[];
      final l = await _pump(tester, const AsyncData(statsSample), onOpen: opened.add);
      for (final (id, tab) in const [
        ('clients', SellerResultsTab.clients),
        ('orders', SellerResultsTab.orders),
        ('rating', SellerResultsTab.rating),
      ]) {
        expect(
          find.descendant(of: _card(id), matching: find.byType(InkWell)),
          findsOneWidget,
          reason: id,
        );
        expect(tester.getSize(_card(id)).height, greaterThanOrEqualTo(48), reason: id);
        await tester.tap(_card(id));
        await tester.pump(const Duration(milliseconds: 300));
        expect(opened.last, tab, reason: id);
      }
      expect(opened, hasLength(3));
      final node = tester.getSemantics(find.bySemanticsLabel(l.sellerStatsClientsA11y('24', 10)));
      expect(node.flagsCollection.isButton, isTrue);
      // Ekran o'quvchi bilan ham ochiladi.
      tester.semantics.tap(find.semantics.byLabel(l.sellerStatsClientsA11y('24', 10)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened.last, SellerResultsTab.clients);
      // Yuklanayotganda ham bosiladi (sahifa o'z skeletini ko'rsatadi); tor joydagi qatorlar ham.
      await _pump(tester, const AsyncLoading(), still: true, onOpen: opened.add);
      await tester.tap(_card('orders'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened.last, SellerResultsTab.orders);
      await _pump(tester, const AsyncData(statsSample), width: 320, lang: 'ru', scale: 2, onOpen: opened.add);
      expect(find.byKey(const ValueKey('seller-stats-rows')), findsOneWidget);
      await tester.tap(_card('rating'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened.last, SellerResultsTab.rating);
      handle.dispose();
    });

    testWidgets('the three cards are the same height', (tester) async {
      await _pump(tester, const AsyncData(statsSample));
      final heights = {
        for (final id in const ['clients', 'orders', 'rating']) tester.getSize(_card(id)).height,
      };
      expect(heights, hasLength(1));
    });

    testWidgets('empty (new lawyer): 0, 0, "New" — grey flat lines and grey stars', (tester) async {
      final l = await _pump(tester, const AsyncData(SellerStats.empty));
      expect(find.descendant(of: _card('clients'), matching: find.text('0')), findsOneWidget);
      expect(find.descendant(of: _card('orders'), matching: find.text('0')), findsOneWidget);
      expect(find.descendant(of: _card('rating'), matching: find.text(l.sellerStatsRatingNew)), findsOneWidget);
      expect(_lines(tester), [SparkShape.empty, SparkShape.empty]);
      final cs = AppTheme.light().colorScheme;
      for (final i in tester.widgetList<Icon>(find.descendant(of: _card('rating'), matching: find.byType(Icon)))) {
        expect(i.icon, AppIcons.star);
        expect(i.color, cs.outline);
      }
      _expectWhole(tester, 'empty');
    });

    testWidgets('loading: glyphs and labels in place, skeletons instead of numbers and lines', (tester) async {
      final l = await _pump(tester, const AsyncLoading(), still: true);
      expect(find.text(l.sellerStatsClients), findsOneWidget);
      expect(find.text(l.sellerStatsRating), findsOneWidget);
      expect(find.descendant(of: _card('clients'), matching: find.byType(Skeleton)), findsNWidgets(2));
      expect(find.descendant(of: _card('rating'), matching: find.byType(Skeleton)), findsNWidgets(2));
      expect(find.byType(Sparkline), findsNothing);
      expect(find.text('0'), findsNothing);
      _expectWhole(tester, 'loading');
    });

    testWidgets('error with nothing to show: the reason and "Retry"', (tester) async {
      var retried = 0;
      final l = await _pump(tester, AsyncError(ApiError(500), StackTrace.empty), onRetry: () => retried++);
      expect(find.byKey(const ValueKey('seller-stats-error')), findsOneWidget);
      expect(find.text(l.sellerStatsTitle), findsOneWidget, reason: 'the header stays');
      expect(_card('clients'), findsNothing);
      await tester.tap(find.text(l.commonRetry));
      expect(retried, 1);
    });

    testWidgets('the rating card alone: "—" in grey when it could not be read; a skeleton while reading', (
      tester,
    ) async {
      await _pump(tester, AsyncData(statsSample.copyWith(rating: SellerStatsRating.unknown)));
      final dash = tester.widget<Text>(find.descendant(of: _card('rating'), matching: find.text('—')));
      expect(dash.style?.color, AppTheme.light().colorScheme.onSurfaceVariant);
      expect(find.text('24'), findsOneWidget, reason: 'the other cards stay');
      expect(_stars(tester), List.filled(5, AppIcons.star));

      await _pump(tester, AsyncData(statsSample.copyWith(rating: SellerStatsRating.loading)), still: true);
      expect(find.descendant(of: _card('rating'), matching: find.byType(Skeleton)), findsNWidgets(2));
      expect(find.text('38'), findsOneWidget);
    });

    testWidgets('a long list read partly: "412+" and "1 250+" on one line; half stars', (tester) async {
      await _pump(tester, const AsyncData(_capped));
      expect(find.text('412+'), findsOneWidget);
      expect(find.text('1\u00A0250+'), findsOneWidget);
      expect(_stars(tester), [...List.filled(4, AppIcons.starFill), AppIcons.starHalf]);
      final gold = AppColors.rating(AppTheme.light().colorScheme);
      for (final i in tester.widgetList<Icon>(find.descendant(of: _card('rating'), matching: find.byType(Icon)))) {
        expect(i.color, gold, reason: 'filled and half stars are gold');
      }
      _expectWhole(tester, 'capped');
    });

    testWidgets('decimal mark: comma in Uzbek and Russian, dot in English', (tester) async {
      await _pump(tester, const AsyncData(statsSample), lang: 'ru');
      expect(find.text('4,8'), findsOneWidget);
      await _pump(tester, const AsyncData(statsSample), lang: 'uz_Cyrl');
      expect(find.text('4,8'), findsOneWidget);
      await _pump(tester, const AsyncData(statsSample), lang: 'en');
      expect(find.text('4.8'), findsOneWidget);
    });

    testWidgets('screen reader: one sentence per card', (tester) async {
      final handle = tester.ensureSemantics();
      final l = await _pump(tester, const AsyncData(statsSample));
      expect(find.bySemanticsLabel(l.sellerStatsClientsA11y('24', 10)), findsOneWidget);
      expect(find.bySemanticsLabel(l.sellerStatsOrdersA11y('38', 31)), findsOneWidget);
      expect(find.bySemanticsLabel(l.sellerStatsRatingA11y('4,8', 17)), findsOneWidget);

      await _pump(tester, const AsyncData(SellerStats.empty));
      expect(find.bySemanticsLabel(l.sellerStatsRatingNewA11y), findsOneWidget);
      await _pump(tester, AsyncData(statsSample.copyWith(rating: SellerStatsRating.unknown)));
      expect(find.bySemanticsLabel(l.sellerStatsRatingUnknownA11y), findsOneWidget);
      handle.dispose();
    });

    testWidgets('no frames when idle: nothing animates once the numbers are shown', (tester) async {
      // Doimiy animatsiya bo'lsa `pumpAndSettle` tugamaydi (vaqt tugaydi).
      await _pump(tester, const AsyncData(statsSample));
      await tester.pumpAndSettle();
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      // Yuklanayotganda "Harakatni kamaytirish"da skelet ham harakatsiz.
      await _pump(tester, const AsyncLoading(), still: true);
      await tester.pumpAndSettle();
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      expect(Skeleton.debugShimmerRunning, isFalse);
    });

    testWidgets('dark theme: brand blue on dark cards, nothing cut', (tester) async {
      await _pump(tester, const AsyncData(statsSample), dark: true);
      final glyph = tester.widget<Image>(find.descendant(of: _card('orders'), matching: find.byType(Image)));
      expect(glyph.color, AppTheme.dark().colorScheme.primary);
      _expectWhole(tester, 'dark');
    });
  });

  group('layout: 320–430 pt × uz / uz_Cyrl / ru / en × text ×1 / ×1.3 / ×2', () {
    const widths = [320.0, 375.0, 393.0, 430.0];
    const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
    const scales = [1.0, 1.3, 2.0];
    for (final width in widths) {
      for (final lang in langs) {
        for (final scale in scales) {
          testWidgets('nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
            for (final (name, stats) in [
              ('data', const AsyncData(statsSample)),
              ('empty', const AsyncData(SellerStats.empty)),
              ('capped', const AsyncData(_capped)),
              ('loading', const AsyncLoading<SellerStats>()),
            ]) {
              await _pump(tester, stats, width: width, lang: lang, scale: scale, still: true);
              final where = '$name, $width pt, $lang, ×$scale';
              _expectWhole(tester, where);
              final columns = find.byKey(const ValueKey('seller-stats-columns'));
              final rows = find.byKey(const ValueKey('seller-stats-rows'));
              expect(columns.evaluate().length + rows.evaluate().length, 1, reason: where);
              // Oddiy matnda 375 pt va kengroq ekranda — 3 ustun (320 pt kirillda nom 0,8 dan
              // kichrayib ketadi — kartalar ustma-ust, bu ham to'g'ri).
              if (scale == 1 && width >= 375) expect(columns, findsOneWidget, reason: '$where: three columns');
              // Hamma karta ko'rinadi va ekran enidan chiqmaydi.
              for (final id in const ['clients', 'orders', 'rating']) {
                final r = tester.getRect(_card(id));
                expect(r.left, greaterThanOrEqualTo(16 - 0.5), reason: '$where: $id');
                expect(r.right, lessThanOrEqualTo(width - 16 + 0.5), reason: '$where: $id');
              }
            }
          });
        }
      }
    }

    testWidgets('new Latin script and dark theme at the narrowest and widest screens', (tester) async {
      for (final width in const [320.0, 430.0]) {
        for (final scale in const [1.0, 2.0]) {
          await _pump(tester, const AsyncData(statsSample), width: width, lang: 'uz_Latn', scale: scale, dark: true);
          _expectWhole(tester, 'uz_Latn dark $width ×$scale');
        }
      }
    });
  });
}
