// Advokat "Buyurtmalar" tabi, buyurtma va taklif sahifalari (2026-11-21, v3 "A"):
//   flutter test test_preview/seller_orders_preview_test.dart → build/previews/seller_orders_*.png
//
// Ma'lumot — `fakes/seller_work_fakes.dart` (xotirada; tarmoq yo'q, amallar
// so'rov yubormaydi). Yo'llar — `app_router.dart` dagidek: tab ildizi
// "orqaga"siz, buyurtma va taklif sahifalari — "orqaga" bilan.
// Pastki oynalar iPhone xavfsiz hududi bilan — build/previews/sheets_seller_orders_*.png.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/complete_order_sheet.dart';

import 'fakes/base_fakes.dart';
import 'fakes/seller_cabinet_fakes.dart';
import 'fakes/seller_work_fakes.dart';
import 'preview_harness.dart';

/// Ko'rinish uchun sotuvchi: navbatchi yurist (rol siyosati hech narsani
/// yopmagan — takliflar ham bor) yoki oddiy advokat ([plain]).
class _Session extends SessionController {
  _Session({this.plain = false, this.empty = false});

  final bool plain;

  /// Kabinetda ham yangi buyurtma yo'q.
  final bool empty;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': plain ? 'advokat' : 'yurist',
      'name': 'Dilnoza Rahimova',
      'account_status': 'active',
    }),
    policy: RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_page_ids': plain
            ? const ['opportunities', 'urgent_jobs', 'lawyer_document_requests', 'lawyer_works', 'organization']
            : const <String>[],
      }),
    ),
    seller: SellerAccess.fromJson({...previewSellerCabinetJson(), if (empty) 'new_orders': const <Object>[]}),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

GoRouter _router(String location) => GoRouter(
  initialLocation: location,
  routes: [
    GoRoute(
      path: Routes.sellerRequests,
      builder: (_, _) => const RequestsScreen(),
      routes: [
        GoRoute(
          path: 'offers/:id',
          builder: (_, s) => SellerOfferScreen(offerId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: 'orders/:id',
          builder: (_, s) => SellerOrderScreen(orderId: s.pathParameters['id']!),
        ),
      ],
    ),
  ],
);

List<Override> _overrides({bool plain = false, bool empty = false, bool loading = false}) => [
  sessionProvider.overrideWith(() => _Session(plain: plain, empty: empty)),
  // Umumiy holat (darvoza, socket, hisoblagichlar) — sessiyasiz (u yuqorida).
  ...basePreviewOverrides().skip(1),
  ...sellerWorkPreviewOverrides(empty: empty, loading: loading),
];

/// Bitta yo'lni chizib saqlaydi. [section] — tabdagi filtr (`?section=`).
Future<void> _page(
  WidgetTester tester,
  String name,
  String location, {
  bool plain = false,
  bool empty = false,
  bool loading = false,
  String lang = 'uz',
  bool dark = false,
  double width = 393,
  double height = 852,
  double textScale = 1,
}) async {
  // Har sahifa yangi provayderlar bilan (oldingi sahifaning holati o'tmasin).
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  final router = _router(location);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: _overrides(plain: plain, empty: empty, loading: loading),
    lang: lang,
    dark: dark,
    size: Size(width, height),
    textScale: textScale,
  );
}

/// Hamma ochiladigan kapsulani ochadi va joriy kadrni saqlaydi.
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  for (var i = 0; i < capsules.evaluate().length; i++) {
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    // Ochiq turganlari yopilmaydi (ochiq kapsulada ichki qism va ajratuvchi chiziq bor).
    final open = find.descendant(of: capsules.at(i), matching: find.byType(Divider)).evaluate().isNotEmpty;
    if (open) continue;
    await tester.ensureVisible(inks.first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(inks.first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// iPhone 11 Pro xavfsiz hududi (44 / 34 pt) — 375 × 812 rasmlar uchun.
void _iphone11Pro(WidgetTester tester) {
  const insets = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// OLDIN (o'zgarishdan oldingi rasm) va KEYIN — yonma-yon.
Widget _board(String before, String after) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(child: Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain)),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane('Oldin', before), const SizedBox(width: 16), pane('Keyin', after)]),
      ),
    );
  },
);

void main() {
  setUpAll(loadPreviewFonts);

  // 2026-11-24 (egasi: "buyurtmalar pagega kirganda avtomatik filtr yonishi kerak emas"):
  // kirishda «Hammasi» — javob kutayotganlar, faol va yakunlanganlar bitta ro'yxatda.
  group('all (2026-11-24, iPhone 11 Pro 375 × 812)', () {
    testWidgets('entry: «Hammasi» (light, full, dark, ru 320, empty) and before / after', (tester) async {
      _iphone11Pro(tester);
      await _page(tester, 'seller_orders_all', Routes.sellerRequests, width: 375, height: 812);
      await _page(tester, 'seller_orders_all_full', Routes.sellerRequests, width: 375, height: 3600);
      await _page(tester, 'seller_orders_all_dark', Routes.sellerRequests, width: 375, height: 812, dark: true);
      await _page(tester, 'seller_orders_all_ru_320', Routes.sellerRequests, lang: 'ru', width: 320, height: 1400);
      await _page(tester, 'seller_orders_all_empty', Routes.sellerRequests, empty: true, width: 375, height: 812);
      await _page(
        tester,
        'seller_orders_all_x13',
        Routes.sellerRequests,
        lang: 'uz_Cyrl',
        textScale: 1.3,
        width: 375,
        height: 812,
      );
      const before = 'build/previews/before_seller_orders.png';
      if (File(before).existsSync()) {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await savePreview(
          tester,
          'seller_orders_before_after',
          _board(before, 'build/previews/seller_orders_all.png'),
          size: const Size(800, 900),
        );
      }
    });
  });

  group('tab', () {
    testWidgets('new (duty profile: assignments and offers)', (tester) async {
      await _page(tester, 'seller_orders_new', Routes.sellerRequestsAt(Routes.sectionNew));
      await _page(tester, 'seller_orders_new_full', Routes.sellerRequestsAt(Routes.sectionNew), height: 2400);
    });

    testWidgets('active and done', (tester) async {
      await _page(tester, 'seller_orders_active', Routes.sellerRequestsAt(Routes.sectionActive));
      await _page(tester, 'seller_orders_active_full', Routes.sellerRequestsAt(Routes.sectionActive), height: 2600);
      await _page(tester, 'seller_orders_done', Routes.sellerRequestsAt(Routes.sectionDone));
    });

    testWidgets('plain advokat, empty, loading, dark, narrow', (tester) async {
      await _page(tester, 'seller_orders_new_advokat', Routes.sellerRequests, plain: true);
      await _page(tester, 'seller_orders_new_empty', Routes.sellerRequests, empty: true);
      await _page(tester, 'seller_orders_loading', Routes.sellerRequestsAt(Routes.sectionActive), loading: true);
      await _page(tester, 'seller_orders_active_dark', Routes.sellerRequestsAt(Routes.sectionActive), dark: true);
      await _page(
        tester,
        'seller_orders_active_ru_320',
        Routes.sellerRequestsAt(Routes.sectionActive),
        lang: 'ru',
        width: 320,
        height: 1400,
      );
      await _page(
        tester,
        'seller_orders_new_cyrl_text13',
        Routes.sellerRequestsAt(Routes.sectionNew),
        lang: 'uz_Cyrl',
        textScale: 1.3,
        height: 1400,
      );
    });
  });

  group('order page', () {
    testWidgets('in progress (checklist, deliver)', (tester) async {
      await _page(tester, 'seller_orders_order_progress', Routes.sellerOrder(sellerWorkPreviewOrderId));
      await _page(
        tester,
        'seller_orders_order_progress_full',
        Routes.sellerOrder(sellerWorkPreviewOrderId),
        height: 2000,
      );
      await _openCapsules(tester);
      await captureCurrent(tester, 'seller_orders_order_progress_capsules');
    });

    testWidgets('awaiting answer, ready (start), review, done, cancelled', (tester) async {
      await _page(tester, 'seller_orders_order_awaiting', Routes.sellerOrder(sellerWorkPreviewAwaitingOrderId));
      await _page(tester, 'seller_orders_order_ready', Routes.sellerOrder(sellerWorkPreviewPaidOrderId));
      await _page(
        tester,
        'seller_orders_order_review',
        Routes.sellerOrder(sellerWorkPreviewReviewOrderId),
        height: 1300,
      );
      await _page(tester, 'seller_orders_order_done', Routes.sellerOrder(sellerWorkPreviewDoneOrderId), height: 1300);
      await _page(tester, 'seller_orders_order_paused', Routes.sellerOrder('ord-paused'), height: 1200);
      await _page(tester, 'seller_orders_order_cancelled', Routes.sellerOrder('ord-cancelled'));
      await _page(tester, 'seller_orders_order_dark', Routes.sellerOrder(sellerWorkPreviewOrderId), dark: true);
    });

    testWidgets('sheets: decline, accept, start, deliver', (tester) async {
      final l = lookupAppLocalizations(const Locale('uz'));
      await _page(tester, 'seller_orders_order_awaiting', Routes.sellerOrder(sellerWorkPreviewAwaitingOrderId));
      await tester.tap(find.text(l.sellerWorkDecline).last);
      await captureCurrent(tester, 'seller_orders_sheet_decline');
      await tester.tap(find.text(l.commonBack).last);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text(l.sellerWorkAccept).last);
      await captureCurrent(tester, 'seller_orders_sheet_accept');

      await _page(tester, 'seller_orders_order_ready', Routes.sellerOrder(sellerWorkPreviewPaidOrderId));
      await tester.tap(find.text(l.sellerWorkStartTitle).last);
      await captureCurrent(tester, 'seller_orders_sheet_start');

      await _page(tester, 'seller_orders_order_progress', Routes.sellerOrder(sellerWorkPreviewOrderId));
      await tester.tap(find.text(l.sellerOrdersDeliverAction).last, warnIfMissed: false);
      await captureCurrent(tester, 'seller_orders_sheet_deliver');
    });
  });

  testWidgets('sheets: checklist item, deliver', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    await _page(
      tester,
      'seller_orders_order_progress_full',
      Routes.sellerOrder(sellerWorkPreviewOrderId),
      height: 2000,
    );
    await tester.tap(find.text('Yozma xulosa tayyorlash'));
    await captureCurrent(tester, 'seller_orders_sheet_checklist');
    await tester.tap(find.text(l.commonBack).last);
    await tester.pump(const Duration(milliseconds: 600));

    // Topshirish oynasi (majburiy bandlar ro'yxati bilan) — to'g'ridan-to'g'ri.
    await tester.pumpWidget(const SizedBox());
    // Oynani ochuvchi sahifa — alohida rasm sifatida saqlanmaydi.
    (await savePreview(
      tester,
      'seller_orders_sheet_deliver_host',
      const _DeliverHost(),
      overrides: _overrides(),
    )).deleteSync();
    await tester.tap(find.text('open'));
    await captureCurrent(tester, 'seller_orders_sheet_deliver');
  });

  // 2026-11-23 (pastki oynalar): iPhone'dagidek xavfsiz hudud bilan — qabul va
  // boshlash (tasdiq — tutqich bor, sudrab yopiladi), rad etish (ChoicePills,
  // sudraladi), topshirish (majburiy bandlar — nuqta bilan; matn — sudralmaydi).
  testWidgets('sheets with the iPhone safe area: accept, decline, start, deliver (light, dark)', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    for (final dark in [false, true]) {
      final suffix = dark ? '_dark' : '';
      _iphone(tester);
      await _page(
        tester,
        'sheets_seller_orders_host',
        Routes.sellerOrder(sellerWorkPreviewAwaitingOrderId),
        dark: dark,
      );
      await tester.tap(find.text(l.sellerWorkAccept).last);
      await captureCurrent(tester, 'sheets_seller_orders_accept$suffix');
      await _back(tester);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text(l.sellerWorkDecline).last);
      await captureCurrent(tester, 'sheets_seller_orders_decline$suffix');

      _iphone(tester);
      await _page(tester, 'sheets_seller_orders_host', Routes.sellerOrder(sellerWorkPreviewPaidOrderId), dark: dark);
      await tester.tap(find.text(l.sellerWorkStartTitle).last);
      await captureCurrent(tester, 'sheets_seller_orders_start$suffix');

      await tester.pumpWidget(const SizedBox());
      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_seller_orders_host',
        const _DeliverHost(),
        overrides: _overrides(),
        dark: dark,
      )).deleteSync();
      await tester.tap(find.text('open'));
      await captureCurrent(tester, 'sheets_seller_orders_deliver$suffix');
      await tester.pumpWidget(const SizedBox());
    }
    final host = File('build/previews/sheets_seller_orders_host.png');
    if (host.existsSync()) host.deleteSync();
  });

  group('offer page', () {
    testWidgets('offer: open, late (red), no deadline', (tester) async {
      await _page(tester, 'seller_orders_offer', Routes.sellerOffer(sellerWorkPreviewOfferId));
      await _page(tester, 'seller_orders_offer_late', Routes.sellerOffer('off-labor'));
      await _page(tester, 'seller_orders_offer_budget', Routes.sellerOffer('off-family'));
      await _page(tester, 'seller_orders_offer_gone', Routes.sellerOffer('off-missing'));
    });
  });
}

/// Buyurtmani yuklab, topshirish oynasini ochadigan sahifa (ko'rinish uchun).
class _DeliverHost extends ConsumerWidget {
  const _DeliverHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(sellerOrderProvider(sellerWorkPreviewOrderId)).value;
    // Nazorat ro'yxati yuklanib tursin (oynada majburiy bandlar ko'rinadi).
    ref.watch(orderChecklistProvider(sellerWorkPreviewOrderId));
    return Scaffold(
      body: Center(
        child: order == null
            ? const SizedBox.shrink()
            : TextButton(onPressed: () => showCompleteOrderSheet(context, order), child: const Text('open')),
      ),
    );
  }
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}

/// "Orqaga" (tizim tugmasi kabi): ildiz navigatorida eng ustidagi oyna yoki sahifa
/// (`PopScope` hisobga olinadi — saqlanmagan o'zgarishda oyna so'raydi).
Future<void> _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
