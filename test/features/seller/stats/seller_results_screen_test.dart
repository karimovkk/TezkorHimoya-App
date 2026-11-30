// "Natijalarim" sahifasi (bosh sahifadagi kartalar bosilganda) haqiqiy
// shriftlar bilan: havoladagi bo'lim, kapsula filtr, Mijozlar (ism — backend
// bergani, ismsiz — "Mijoz", telefon — faqat server ochgan bo'lsa va
// yashirilgan ko'rinishda; bosilsa — eng yangi buyurtma), Buyurtmalar (ISH,
// holat; bosilsa — buyurtma sahifasi), Reyting (backend bahosi, sharhlar;
// soxta sharh yo'q), to'rt holat (skelet, xato va "Qayta urinish", bo'sh,
// ma'lumot), tinch turganda kadr yo'q; 320–430 pt × uz / uz_Cyrl / ru / en ×
// tizim matni ×1 / ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z
// bo'linmaydi, toshmaydi. Tarmoq yo'q (soxta API).
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/sparkline.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_results_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_client_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_order_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_review_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_skeleton.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../home/seller_home_fixtures.dart';
import '../work/work_fakes.dart';
import 'seller_results_fixtures.dart';

final _now = DateTime(2026, 11, 21, 15, 30);

const _rated = resultsRatingJson;

/// Soxta server: buyurtmalar, reyting va ommaviy profil (sharhlar).
FakeWorkApi _api({
  List<Map<String, dynamic>>? orders,
  Object? ordersError,
  Map<String, dynamic> rating = _rated,
  Object? ratingError,
  List<Map<String, dynamic>>? reviews,
  Object? profileError,
  Future<Object?>? hold,
}) => homeApi(
  orders: orders ?? resultsSampleOrders(_now),
  ordersError: ordersError,
  extra: {
    if (hold != null) 'GET /marketplace/me/orders': (_, _) => hold,
    'GET /marketplace/me/rating': (_, _) {
      if (ratingError != null) throw ratingError;
      return rating;
    },
    'GET /marketplace/lawyers/u-advocate': (_, _) {
      if (profileError != null) throw profileError;
      return resultsPublicProfile(reviews: reviews);
    },
    'GET /marketplace/lawyers/u-advocate/services': (_, _) => const {'items': <Object>[]},
  },
);

Future<(AppLocalizations, GoRouter)> _pump(
  WidgetTester tester, {
  String tab = 'clients',
  FakeWorkApi? api,
  double width = 393,
  double height = 900,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool settle = true,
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
  final router = GoRouter(
    initialLocation: Routes.sellerResultsAt(tab),
    routes: [
      GoRoute(
        path: Routes.sellerResults,
        builder: (_, s) => SellerResultsScreen(tab: s.uri.queryParameters['tab'] ?? ''),
      ),
      GoRoute(
        path: '/s/requests/orders/:id',
        builder: (_, s) => Scaffold(body: Text('route:${s.uri}')),
      ),
      GoRoute(
        path: Routes.sellerClients,
        builder: (_, s) => Scaffold(body: Text('route:${s.uri}')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...homeOverrides(api ?? _api(), () => HomeSession(homeSessionState())),
        sellerStatsClockProvider.overrideWithValue(() => _now),
      ],
      child: MaterialApp.router(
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
              .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true, accessibleNavigation: false),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return (AppLocalizations.of(tester.element(find.byType(SellerResultsScreen))), router);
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

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  group('tabs', () {
    testWidgets('the link opens its tab; the capsules switch tabs (one row, the selected one is a button)', (
      tester,
    ) async {
      final (l, _) = await _pump(tester, tab: 'orders');
      expect(find.byKey(const ValueKey('seller-results-summary-orders')), findsOneWidget);
      expect(find.byType(ResultsOrderTile), findsWidgets);
      expect(find.byType(ResultsClientTile), findsNothing);

      await tester.tap(find.text(l.sellerStatsRating));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('seller-results-summary-rating')), findsOneWidget);

      await tester.tap(find.text(l.sellerStatsClients));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('seller-results-summary-clients')), findsOneWidget);
      expect(find.byType(ResultsClientTile), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unknown tab — overview (analytics)', (tester) async {
      await _pump(tester, tab: 'nimadir');
      expect(find.byKey(const ValueKey('seller-results-overview')), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-results-hero')), findsOneWidget);
    });
  });

  group('clients', () {
    testWidgets('the big number and the larger 8-week line; one row per client, latest first', (tester) async {
      final (l, _) = await _pump(tester);
      final summary = find.byKey(const ValueKey('seller-results-summary-clients'));
      expect(find.descendant(of: summary, matching: find.text('5')), findsOneWidget);
      expect(find.descendant(of: summary, matching: find.byType(Sparkline)), findsOneWidget);
      expect(tester.getSize(find.byType(Sparkline)).height, greaterThanOrEqualTo(60), reason: 'drawn larger');
      expect(find.text(l.sellerStatsPageClientsRecent(4)), findsOneWidget);
      expect(find.text(l.sellerStatsPageClientsList), findsOneWidget);
      expect(find.text('Karimova Dilfuza'), findsOneWidget);
      expect(
        find.text('${l.sellerStatsPageClientOrders(3)} · ${l.sellerStatsPageClientLast('20.11.2026')}'),
        findsOneWidget,
      );
      // Ismsiz mijoz — "Mijoz" (ism o'ylab topilmaydi).
      await _scrollTo(tester, find.text(l.sellerStatsPageClientNoName));
      expect(find.text(l.sellerStatsPageClientNoName), findsOneWidget);
      await _scrollTo(tester, find.text('Rahimov Bobur'));
      expect(find.byType(ResultsClientTile), findsNWidgets(5));
      _expectWhole(tester, 'clients');
    });

    testWidgets('phone: masked and only when the server opened it', (tester) async {
      await _pump(tester);
      expect(find.text('+998 90 *** ** 67'), findsOneWidget);
      expect(find.textContaining('+998901234567'), findsNothing, reason: 'never in full');
      expect(find.textContaining('93 ***'), findsNothing, reason: 'the hidden phone is not shown');
    });

    testWidgets('"See all" over the clients list opens the client base (/s/clients)', (tester) async {
      final (l, _) = await _pump(tester);
      await tester.tap(find.text(l.sellerHomeSeeAll));
      await tester.pumpAndSettle();
      expect(find.text('route:${Routes.sellerClients}'), findsOneWidget);
    });

    testWidgets('tap a client: his latest order opens', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Karimova Dilfuza'));
      await tester.pumpAndSettle();
      expect(find.text('route:/s/requests/orders/r1'), findsOneWidget);
    });

    testWidgets('screen reader: a row is one button with the name, orders and date', (tester) async {
      final handle = tester.ensureSemantics();
      final (l, _) = await _pump(tester);
      final label = [
        'Toshmatov Akmal',
        '${l.sellerStatsPageClientOrders(2)} · ${l.sellerStatsPageClientLast('18.11.2026')}',
      ].join(', ');
      expect(find.bySemanticsLabel(label), findsOneWidget);
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('rows are at least 48 pt tall', (tester) async {
      await _pump(tester);
      for (final e in find.byType(ResultsClientTile).evaluate()) {
        expect(e.size!.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('orders', () {
    testWidgets('the number, the weekly line and the taken orders newest first; tap — the order page', (tester) async {
      final (l, _) = await _pump(tester, tab: 'orders');
      final summary = find.byKey(const ValueKey('seller-results-summary-orders'));
      expect(find.descendant(of: summary, matching: find.text('8')), findsOneWidget);
      expect(find.text(l.sellerStatsPageOrdersRecent(7)), findsOneWidget);
      expect(find.text('Mehnat shartnomasi ekspertizasi'), findsOneWidget);
      expect(find.text('#MP-r1'), findsOneWidget);
      expect(find.text('#MP-r9'), findsNothing, reason: 'waiting for the payment — not taken');
      // Baholangan: yulduz va baho.
      await _scrollTo(tester, find.byKey(const ValueKey('seller-results-order-r3')));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('seller-results-order-r3')),
          matching: find.byIcon(AppIcons.starFill),
        ),
        findsOneWidget,
      );
      _expectWhole(tester, 'orders');
      await tester.tap(find.byKey(const ValueKey('seller-results-order-r3')));
      await tester.pumpAndSettle();
      expect(find.text('route:/s/requests/orders/r3'), findsOneWidget);
    });
  });

  group('rating', () {
    testWidgets('the backend score, gold stars, the number of ratings, the note and the reviews', (tester) async {
      final (l, _) = await _pump(tester, tab: 'rating', height: 2800);
      expect(find.text('4,8'), findsOneWidget);
      expect(find.text(l.lawyersCardReviews(17)), findsOneWidget);
      expect(find.text(l.sellerStatsPageRatingNote), findsOneWidget);
      expect(find.text(l.lawyersReviewsTitle), findsOneWidget);
      expect(find.byType(ResultsReviewTile), findsNWidgets(3));
      expect(find.text('Karimova D.'), findsOneWidget);
      expect(find.text(l.lawyersReviewAnonymous), findsOneWidget, reason: 'no author — "Client"');
      _expectWhole(tester, 'rating');
    });

    testWidgets('breakdown, metrics, the 5…1 distribution and the reply under a review (all from the backend)', (
      tester,
    ) async {
      final (l, _) = await _pump(tester, tab: 'rating', height: 1600);
      final handle = tester.ensureSemantics();
      await tester.pump();
      // Sharhlar: 5, 4, 5 — taqsimotda 5 yulduz: 2, 4 yulduz: 1.
      expect(find.bySemanticsLabel(l.sellerStatsStarsRowA11y(5, 2)), findsOneWidget);
      expect(find.bySemanticsLabel(l.sellerStatsStarsRowA11y(4, 1)), findsOneWidget);
      handle.dispose();
      expect(find.text(l.sellerStatsBreakdownTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-results-breakdown')), findsOneWidget);
      expect(find.text(l.sellerStatsFactorClientReviews), findsOneWidget);
      expect(find.text('${l.sellerStatsWeight('30%')} · ${l.sellerStatsHintClientReviews}'), findsOneWidget);
      expect(find.text(l.sellerStatsPenComplaints(1)), findsOneWidget);
      expect(find.text('\u22120'), findsNothing);
      await _scrollTo(tester, find.byKey(const ValueKey('seller-results-facts')));
      expect(find.text(l.sellerStatsFactsTitle), findsOneWidget);
      expect(find.text(l.sellerStatsCompletedValue(12, 15).replaceAll(' ', '\u00A0')), findsOneWidget);
      await _scrollTo(tester, find.text('Rahmat! Yana murojaat qiling.'));
      expect(find.text(l.sellerStatsReply), findsOneWidget);
    });

    testWidgets('no seller profile (404): no breakdown and no metrics, only "New"', (tester) async {
      final api = homeApi(
        orders: resultsSampleOrders(_now),
        extra: {
          'GET /marketplace/me/rating': (_, _) => throw ApiError(404),
          'GET /marketplace/lawyers/u-advocate': (_, _) => resultsPublicProfile(),
          'GET /marketplace/lawyers/u-advocate/services': (_, _) => const {'items': <Object>[]},
        },
      );
      final (l, _) = await _pump(tester, tab: 'rating', api: api);
      expect(find.byKey(const ValueKey('seller-results-breakdown')), findsNothing);
      expect(find.byKey(const ValueKey('seller-results-facts')), findsNothing);
      expect(find.text(l.sellerStatsBreakdownTitle), findsNothing);
    });

    testWidgets('not rated yet: "New", grey stars, the explanation; no reviews — the empty view, no fakes', (
      tester,
    ) async {
      final (l, _) = await _pump(
        tester,
        tab: 'rating',
        api: _api(rating: const {'rating_status': 'unrated'}, reviews: const []),
      );
      expect(find.text(l.sellerStatsRatingNew), findsOneWidget);
      expect(find.text(l.sellerStatsPageRatingNewNote), findsOneWidget);
      expect(find.byType(ResultsReviewTile), findsNothing);
      expect(find.byKey(const ValueKey('seller-results-empty-rating')), findsOneWidget);
      expect(find.text(l.lawyersReviewsEmpty), findsOneWidget);
    });

    testWidgets('the rating could not be read: grey "—" and "Retry" in the card; the reviews stay', (tester) async {
      var fail = true;
      final api = homeApi(
        orders: resultsSampleOrders(_now),
        extra: {
          'GET /marketplace/me/rating': (_, _) {
            if (fail) throw ApiError(500);
            return _rated;
          },
          'GET /marketplace/lawyers/u-advocate': (_, _) => resultsPublicProfile(),
          'GET /marketplace/lawyers/u-advocate/services': (_, _) => const {'items': <Object>[]},
        },
      );
      final (l, _) = await _pump(tester, tab: 'rating', api: api);
      expect(find.text('—'), findsOneWidget);
      expect(find.byType(ResultsReviewTile), findsNWidgets(3));
      fail = false;
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text('4,8'), findsOneWidget);
    });

    testWidgets('both failed: the page error with "Retry"', (tester) async {
      await _pump(
        tester,
        tab: 'rating',
        api: _api(ratingError: ApiError(500), profileError: ApiError(500)),
      );
      expect(find.byType(ErrorView), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('loading: a skeleton, no numbers', (tester) async {
      final hold = Completer<Object?>();
      await _pump(tester, api: _api(hold: hold.future), settle: false);
      expect(find.byType(ResultsSkeleton), findsOneWidget);
      expect(find.byType(ResultsClientTile), findsNothing);
      hold.complete({'items': resultsSampleOrders(_now), 'count': 9});
      await tester.pumpAndSettle();
      expect(find.byType(ResultsClientTile), findsWidgets);
    });

    testWidgets('error with nothing to show: ErrorView and "Retry" reads the list again', (tester) async {
      var fail = true;
      final api = homeApi(
        orders: resultsSampleOrders(_now),
        extra: {
          'GET /marketplace/me/orders': (_, _) {
            if (fail) throw ApiError(500);
            return {'items': resultsSampleOrders(_now), 'count': 9};
          },
          'GET /marketplace/me/rating': (_, _) => _rated,
        },
      );
      final (l, _) = await _pump(tester, api: api);
      expect(find.byType(ErrorView), findsOneWidget);
      fail = false;
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(ResultsClientTile), findsNWidgets(5));
    });

    testWidgets('empty (new lawyer): 0 and the empty view on both lists', (tester) async {
      final (l, _) = await _pump(tester, api: _api(orders: const []));
      expect(find.text('0'), findsOneWidget);
      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text(l.sellerStatsPageClientsEmptyTitle), findsOneWidget);
      await tester.tap(find.text(l.sellerStatsOrders));
      await tester.pumpAndSettle();
      expect(find.text(l.sellerStatsPageOrdersEmptyTitle), findsOneWidget);
      _expectWhole(tester, 'empty');
    });

    testWidgets('pull to refresh reads the list and the rating again', (tester) async {
      final api = _api();
      await _pump(tester, api: api);
      final lists = api.count('GET /marketplace/me/orders');
      final ratings = api.count('GET /marketplace/me/rating');
      await tester.fling(find.byType(Scrollable).last, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(api.count('GET /marketplace/me/orders'), greaterThan(lists));
      expect(api.count('GET /marketplace/me/rating'), greaterThan(ratings));
    });

    testWidgets('no frames when idle', (tester) async {
      await _pump(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    });

    testWidgets('dark theme: nothing cut', (tester) async {
      for (final tab in const ['clients', 'orders', 'rating']) {
        await _pump(tester, tab: tab, dark: true);
        _expectWhole(tester, 'dark $tab');
      }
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
            for (final tab in const ['clients', 'orders', 'rating']) {
              await _pump(tester, tab: tab, width: width, height: 1600, lang: lang, scale: scale);
              _expectWhole(tester, '$tab, $width pt, $lang, ×$scale');
              // Hech narsa ekran enidan chiqmaydi.
              for (final f in [
                find.byType(ResultsClientTile),
                find.byType(ResultsOrderTile),
                find.byType(ResultsReviewTile),
              ]) {
                for (final e in f.evaluate()) {
                  final box = e.renderObject! as RenderBox;
                  final r = box.localToGlobal(Offset.zero) & box.size;
                  expect(r.left, greaterThanOrEqualTo(16 - 0.5), reason: '$tab $width $lang ×$scale');
                  expect(r.right, lessThanOrEqualTo(width - 16 + 0.5), reason: '$tab $width $lang ×$scale');
                }
              }
            }
          });
        }
      }
    }

    testWidgets('new Latin script at the narrowest and widest screens', (tester) async {
      for (final width in const [320.0, 430.0]) {
        for (final tab in const ['clients', 'orders', 'rating']) {
          await _pump(tester, tab: tab, width: width, height: 1600, lang: 'uz_Latn', scale: 2, dark: true);
          _expectWhole(tester, 'uz_Latn $tab $width');
        }
      }
    });
  });
}
