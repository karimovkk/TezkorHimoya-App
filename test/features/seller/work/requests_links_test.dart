import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';

import 'work_fakes.dart';

/// Navigatsiya (2026-11-21, v3 "A"): "Buyurtmalar" tabiga olib boradigan
/// havolalar (`?section=`) o'z filtrini ochadi — eski qiymatlar ham
/// (`offers` → "Yangi", `orders` → "Faol"); havola qo'llangach yo'l
/// tozalanadi. Topilmagan taklif va buyurtmadan — "Buyurtmalar".

class _NoOffers extends OffersController {
  @override
  Future<OffersState> build() async => const OffersState(items: []);
}

class _NoOrders extends SellerOrdersController {
  @override
  Future<SellerOrdersState> build() async => const SellerOrdersState(items: [], hasMore: false, pagedCount: 0);
}

class _MissingOrder extends SellerOrderController {
  _MissingOrder(super.orderId);

  @override
  Future<SellerOrder> build() async => throw const SellerOrderNotFound();
}

MaterialApp _app(GoRouter router) => MaterialApp.router(
  locale: const Locale('uz'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  routerConfig: router,
);

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// [child] ni `/test` da ochadi; "Buyurtmalar" tabi — yo'lni yozuvchi sahifa.
Future<void> _pump(WidgetTester tester, Widget child, {List<Override> extra = const []}) async {
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(
        path: '/test',
        builder: (_, _) => Scaffold(body: child),
      ),
      GoRoute(
        path: Routes.sellerRequests,
        builder: (_, s) => Scaffold(body: Text('route:${s.uri}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(retry: (_, _) => null, overrides: [...workOverrides(FakeWorkApi({})), ...extra], child: _app(router)),
  );
  await _frames(tester);
}

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));

  test('section links are tab roots (opened with go); urgent and documents go to their own pages', () {
    expect(Routes.sellerRequestsAt(Routes.sectionNew), '/s/requests?section=new');
    for (final s in [
      Routes.sectionNew,
      Routes.sectionActive,
      Routes.sectionDone,
      Routes.sectionOffers,
      Routes.sectionOrders,
    ]) {
      expect(Routes.isTabRoot(Routes.sellerRequestsAt(s)), isTrue, reason: s);
      expect(sellerSectionRedirect(Uri.parse(Routes.sellerRequestsAt(s))), isNull, reason: s);
    }
    expect(sellerSectionRedirect(Uri.parse(Routes.sellerRequestsAt(Routes.sectionUrgent))), Routes.sellerUrgentList);
    expect(
      sellerSectionRedirect(Uri.parse(Routes.sellerRequestsAt(Routes.sectionDocuments))),
      Routes.sellerDocumentsList,
    );
  });

  test('section values map to the filter (old values too)', () {
    expect(RequestsScreen.filterOf(Routes.sectionNew), SellerOrdersFilter.fresh);
    expect(RequestsScreen.filterOf(Routes.sectionOffers), SellerOrdersFilter.fresh);
    expect(RequestsScreen.filterOf(Routes.sectionActive), SellerOrdersFilter.active);
    expect(RequestsScreen.filterOf(Routes.sectionOrders), SellerOrdersFilter.active);
    expect(RequestsScreen.filterOf(Routes.sectionDone), SellerOrdersFilter.done);
    expect(RequestsScreen.filterOf('urgent'), isNull);
  });

  testWidgets('a ?section= link picks the filter, then the location is cleaned', (tester) async {
    final router = GoRouter(
      initialLocation: Routes.sellerRequests,
      routes: [GoRoute(path: Routes.sellerRequests, builder: (_, _) => const RequestsScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...workOverrides(
            FakeWorkApi({
              'GET /orders': (_, _) => const {'orders': <Object>[]},
            }),
          ),
          sellerOrdersProvider.overrideWith(_NoOrders.new),
        ],
        child: _app(router),
      ),
    );
    await _frames(tester);
    SellerOrdersFilter selected() =>
        tester.widget<CapsuleFilterBar<SellerOrdersFilter>>(find.byType(CapsuleFilterBar<SellerOrdersFilter>)).value;
    expect(selected(), SellerOrdersFilter.all, reason: 'kirishda «Hammasi» — havolasiz filtr yonmaydi');

    for (final (section, filter) in [
      (Routes.sectionOrders, SellerOrdersFilter.active),
      (Routes.sectionDone, SellerOrdersFilter.done),
      (Routes.sectionOffers, SellerOrdersFilter.fresh),
      (Routes.sectionActive, SellerOrdersFilter.active),
      (Routes.sectionNew, SellerOrdersFilter.fresh),
    ]) {
      router.go(Routes.sellerRequestsAt(section));
      await _frames(tester);
      expect(selected(), filter, reason: section);
      expect(router.routerDelegate.currentConfiguration.uri.toString(), Routes.sellerRequests, reason: section);
    }
  });

  testWidgets('an offer that is gone: back to the new orders', (tester) async {
    await _pump(tester, const SellerOfferScreen(offerId: 'of-1'), extra: [offersProvider.overrideWith(_NoOffers.new)]);
    expect(find.text(l.sellerWorkOfferGone), findsOneWidget);
    await tester.tap(find.text(l.shellRequests));
    await _frames(tester);
    expect(find.text('route:/s/requests?section=new'), findsOneWidget);
  });

  testWidgets('a missing marketplace order: back to the active orders', (tester) async {
    await _pump(
      tester,
      const SellerOrderScreen(orderId: 'mo-1'),
      extra: [sellerOrderProvider.overrideWith2(_MissingOrder.new)],
    );
    expect(find.text(l.sellerWorkOrderMissingTitle), findsOneWidget);
    await tester.tap(find.text(l.shellRequests));
    await _frames(tester);
    expect(find.text('route:/s/requests?section=active'), findsOneWidget);
  });

  test('2026-11-23: TH AI links for an order and its checklist (web OrderHeader / OrderChecklist)', () {
    final o = SellerOrder.fromJson({'id': 'mo-7', 'work_id': 'MP-20261121-0042', 'service_title': 'Ijara shartnomasi'});
    final page = Uri.parse(sellerOrderAiRoute(o, phase: 'inProgress'));
    expect(page.path, Routes.sellerAiAbout, reason: 'above the order page (2026-11-23)');
    expect(page.queryParameters, {
      'page': 'lawyer_work_detail',
      'entity': 'service_order',
      'id': 'mo-7',
      'title': 'MP-20261121-0042 · Ijara shartnomasi',
      'c_work_id': 'MP-20261121-0042',
      'c_phase': 'inProgress',
    });
    expect(Uri.parse(sellerOrderAiRoute(o, checklist: true)).queryParameters['page'], 'lawyer_checklist');
    expect(Uri.parse(sellerOrderAiRoute(o)).queryParameters.containsKey('c_phase'), isFalse, reason: 'empty dropped');
  });
}
