// Advokat/yurist bosh sahifasi (v3 "A", egasi tasdiqlagan prototip,
// 2026-11-21; kechqurun egasi qo'shdi — AI maydoni, "Natijalarim"):
// bo'limlar tartibi, rol va siyosat bo'yicha "Bo'limlar" kartalari, AI
// maydoni (TH AI sahifasiga; rad etilganda — yo'q), yangi buyurtma kartasi,
// "Jarayondagi ishlar", "Natijalarim", tasdiqdan o'tish holatlari (qadamlar /
// yuborish / tekshiruvda / tuzatish; AI va natijalarsiz, so'rovsiz), navigatsiya va yangilash xatolari; ko'rinish
// modeli (sof funksiyalar). Ichki sahifalar — `cabinet_pages_test.dart`,
// joylashuv matritsasi — `test/features/seller/home/seller_home_layout_test.dart`.
// Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_home.dart' hide SellerHomeCases;
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/home_cases.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

import '../../../../test_preview/fakes/scanner_fakes.dart' show FakeDocScanner;
import '../home/seller_home_fixtures.dart';
import '../work/work_fakes.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

/// Ochilgan sahifalar (navigatsiya tekshiruvi): manzil matni bilan.
class _Probe extends StatelessWidget {
  const _Probe(this.location);

  final String location;

  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('probe $location')));
}

GoRouter _router() {
  GoRoute probe(String path) => GoRoute(path: path, builder: (_, s) => _Probe(s.uri.toString()));
  return GoRouter(
    initialLocation: Routes.cabinet,
    routes: [
      GoRoute(path: Routes.cabinet, builder: (_, _) => const CabinetScreen()),
      for (final p in [
        Routes.sellerRequests,
        '/s/requests/orders/:id',
        '/s/requests/offers/:id',
        Routes.sellerUrgentList,
        Routes.sellerDocumentsList,
        Routes.services,
        Routes.cases,
        Routes.availability,
        Routes.license,
        Routes.experience,
        Routes.achievements,
        Routes.sellerProfileEdit,
        Routes.support,
        Routes.onboarding,
        Routes.notifications,
        Routes.sellerChats,
        '/s/chats/:roomId',
        Routes.sellerAi,
        Routes.sellerDocRequests,
        Routes.recordings,
        // 2026-11-23: ish joyi bo'limlari.
        Routes.sellerClients,
        Routes.sellerTasks,
        Routes.sellerCalendar,
        Routes.sellerFiles,
        Routes.scans,
        Routes.meetings,
        Routes.sellerCalls,
        Routes.sellerTemplates,
        Routes.organizations,
      ])
        probe(p),
    ],
  );
}

/// Bosh sahifa ilova temasi va tilida (haqiqiy router bilan — havolalar ochiladi).
Future<void> _pump(
  WidgetTester tester,
  FakeWorkApi api,
  HomeSession Function() session, {
  Locale locale = const Locale('uz'),
  Size size = const Size(480, 3400),
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = _router();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [...homeOverrides(api, session), ...extra],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await _frames(tester);
}

/// Kadrlar qo'lda (sanoq har soniyada qayta quriladi — `pumpAndSettle` tugamaydi).
Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Daraxt yopiladi: sanoq va belgilar taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Ochilgan sahifa (pastki menyu ildizi — `go`, qolgani — `push`).
Finder _opened(String location) => find.text('probe $location');

/// "Bo'limlar" kartalarining nomlari (tartibda).
List<String> _grid(WidgetTester tester) => [
  for (final e in find.byType(ServiceGrid).evaluate()) ...(e.widget as ServiceGrid).items.map((i) => i.label),
];

HomeSession Function() _session({
  String role = 'advokat',
  bool limited = false,
  Map<String, dynamic>? cabinet,
  List<String>? hidden,
  String lexgoId = '',
  Object? reloadError,
  int okReloads = 0,
}) =>
    () => HomeSession(
      homeSessionState(role: role, limited: limited, cabinet: cabinet, hidden: hidden, lexgoId: lexgoId),
      reloadError: reloadError,
      okReloads: okReloads,
    );

/// Bosh sahifadagi bloklar tepadan pastga (kalitlari, ekrandagi tartibda).
List<String> _blocks(WidgetTester tester) {
  final keys = <(double, String)>[
    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate())
      if ((e.widget.key! as ValueKey<String>).value.startsWith('seller-home-block-'))
        (
          tester.getTopLeft(find.byWidget(e.widget)).dy,
          (e.widget.key! as ValueKey<String>).value.substring('seller-home-block-'.length),
        ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, k) in keys) k];
}

/// TH AI ruxsati tekshiruvi rad etildi (`GET /api/ai/capabilities` 403).
final _aiDenied = <String, WorkRoute>{
  'GET /api/ai/capabilities': (_, _) => throw ApiError(403, code: 'lawyer_copilot_role_required'),
};

void main() {
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  group('approved advocate (production policy)', () {
    final cabinet = homeCabinetJson(
      newOrders: [
        homeCabinetOrder(),
        homeCabinetOrder(id: 'mo-9', workId: 'MP-9', left: const Duration(minutes: 50)),
      ],
    );
    final orders = [
      homeWaitingOrder(),
      homeWorkingOrder(),
      homePaidOrder(),
      homeWorkingOrder(id: 'mo-4', workId: 'MP-4', due: const Duration(days: 8)),
    ];

    // Tartib egasiniki (2026-11-21); javob kutayotgan buyurtma 2026-11-23 dan
    // "Bo'limlar"dan oldin — 3 qatorli to'r uni birinchi ekrandan chiqarardi.
    testWidgets('order: AI → waiting new order → sections → cases → results; no old blocks', (tester) async {
      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));

      expect(_blocks(tester), ['ai', 'new', 'grid', 'calendar', 'cases', 'stats']);
      final newTitle = find.text('${_l.sellerCabinetNewOrders}\u00A0·\u00A02');
      expect(
        newTitle,
        findsOneWidget,
        reason: 'the count is the Orders badge and "New · N" (pendingAnswerCountProvider)',
      );
      expect(find.byType(AiAskField), findsOneWidget);
      expect(find.text(_l.sellerHomeSections), findsOneWidget);
      expect(find.text('${_l.sellerHomeInProgress}\u00A0·\u00A03'), findsOneWidget);
      expect(find.text(_l.sellerStatsTitle), findsOneWidget);
      // AI maydoni — sarlavha ostida, eng tepada; natijalar — eng pastda.
      expect(
        tester.getTopLeft(find.byType(AiAskField)).dy,
        lessThan(tester.getTopLeft(find.text(_l.sellerHomeSections)).dy),
      );
      expect(
        tester.getTopLeft(find.text('${_l.sellerHomeInProgress}\u00A0·\u00A03')).dy,
        lessThan(tester.getTopLeft(find.text(_l.sellerStatsTitle)).dy),
      );
      await _close(tester);
    });

    testWidgets('AI field: the client capsule with the lawyer hint; empty → TH AI, a question → TH AI with q', (
      tester,
    ) async {
      final api = homeApi(orders: orders);
      await _pump(tester, api, _session(cabinet: cabinet));
      final field = find.byType(AiAskField);
      expect(tester.widget<AiAskField>(field).hints.first, _l.lawyerAiHints.split('\n').first.trim());
      expect(api.count('GET /api/ai/capabilities'), 1, reason: 'one silent access check');

      await tester.tap(find.descendant(of: field, matching: find.byType(IconButton)));
      await _frames(tester);
      expect(_opened(Routes.sellerAi), findsOneWidget);
      await _close(tester);

      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));
      await tester.enterText(
        find.descendant(of: find.byType(AiAskField), matching: find.byType(TextField)),
        '  Muddat qachon tugaydi?  ',
      );
      await tester.pump();
      await tester.tap(find.descendant(of: find.byType(AiAskField), matching: find.byType(IconButton)));
      await _frames(tester);
      final opened = find.textContaining('probe ${Routes.sellerAi}?q=');
      expect(opened, findsOneWidget);
      final uri = Uri.parse(tester.widget<Text>(opened).data!.substring('probe '.length));
      expect(uri.queryParameters['q'], 'Muddat qachon tugaydi?');
      expect(uri.queryParameters['t'], isNotEmpty);
      await _close(tester);
    });

    testWidgets('TH AI denied by the backend (403): no AI field, nothing jumps into its place', (tester) async {
      await _pump(tester, homeApi(orders: orders, extra: _aiDenied), _session(cabinet: cabinet));
      expect(find.byType(AiAskField), findsNothing);
      expect(_blocks(tester), ['new', 'grid', 'calendar', 'cases', 'stats']);
      expect(find.text(_l.commonPageClosed), findsNothing, reason: 'the probe is silent (no "section closed" snack)');
      await _close(tester);
    });

    testWidgets('results at the bottom: clients, orders, rating from the loaded orders and /marketplace/me/rating', (
      tester,
    ) async {
      final api = homeApi(
        orders: orders,
        extra: {
          'GET /marketplace/me/rating': (_, _) => const {
            'rating_status': 'rated',
            'public_rating': 4.8,
            'reviews_count': 17,
          },
        },
      );
      await _pump(tester, api, _session(cabinet: cabinet));
      final section = find.byType(SellerStatsSection);
      await tester.ensureVisible(section);
      await _frames(tester, 2);
      Finder card(String id) => find.byKey(ValueKey('seller-stats-$id'));
      // Olingan: ish ketyapti (2 ta, bitta mijoz) va to'langan — javob kutayotgani sanalmaydi.
      expect(find.descendant(of: card('clients'), matching: find.text('2')), findsOneWidget);
      expect(find.descendant(of: card('orders'), matching: find.text('3')), findsOneWidget);
      expect(find.descendant(of: card('rating'), matching: find.text('4,8')), findsOneWidget);
      expect(api.count('GET /marketplace/me/rating'), 1);
      // Karta bosiladi — "Natijalarim" sahifasining o'sha bo'limi (2026-11-21; yo'l —
      // `seller_navigation_test`): har kartada bitta bosiladigan joy.
      expect(find.descendant(of: section, matching: find.byType(InkWell)), findsNWidgets(3));
      await _close(tester);
    });

    testWidgets('ONE new-order card: ISH number, client, question, blue countdown, two buttons', (tester) async {
      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));

      expect(find.byType(DecisionCard), findsOneWidget, reason: 'only the nearest deadline');
      final card = find.byType(DecisionCard);
      expect(find.descendant(of: card, matching: find.textContaining('MP-20261121-0533')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Sardor Aliyev')), findsOneWidget);
      // 2026-11-27: yagona bosh — "Mijoz" yozuvisiz (avatar va ism), xizmat nomi raqamdan keyin.
      expect(find.descendant(of: card, matching: find.text(_l.sellerWorkFactClient)), findsNothing);
      expect(find.descendant(of: card, matching: find.text("Ajrashish bo'yicha maslahat")), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(_l.coreKitReadMore)), findsOneWidget);
      final bar = tester.widget<StateBar>(find.descendant(of: card, matching: find.byType(StateBar)));
      expect(bar.title, _l.sellerKitAnswerNow);
      // Ixcham bar; nima bo'lishi — ostida kulrang izoh.
      expect(bar.text, isEmpty);
      expect(find.descendant(of: card, matching: find.text(_l.sellerOrdersAnswerAssignHint)), findsOneWidget);
      expect(bar.tone, StateBarTone.info);
      expect(bar.time, matches(RegExp(r'^2[34]:\d\d$')));
      expect(find.descendant(of: card, matching: find.widgetWithText(WideButton, _l.sellerWorkAccept)), findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.widgetWithText(WideButton, _l.sellerWorkDecline)),
        findsOneWidget,
      );
      await _close(tester);
    });

    // 2026-11-23 (egasi: "yaxshiroq bo'limlar — tushunarliroq, muhimroqlarini"): kundalik
    // ish bo'limlari — odamlar va vaqt · hujjatlar · uchrashuv.
    // 2026-11-23 (egasi: "6 ta bo'lim qolsin", "bitta bo'limni 2-3 xil qilib yubormang").
    testWidgets('sections: 6 daily-work cards in two full rows; nothing that lives elsewhere on the page', (
      tester,
    ) async {
      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));

      expect(_grid(tester), [
        _l.sellerClientsTitle,
        _l.tasksTitle,
        _l.workspaceTitle,
        _l.docRequestsSellerMenu,
        _l.sellerHomeCalls,
        _l.recordingsMenu,
      ]);
      // Kalendar (bosh sahifadagi oy) va skaner (sarlavhadagi kamera va Fayllarim) to'rda takrorlanmaydi.
      for (final dup in [_l.calendarTitle, _l.navWorkspaceScanner]) {
        expect(_grid(tester), isNot(contains(dup)), reason: dup);
      }
      final grid = tester.widget<ServiceGrid>(find.byType(ServiceGrid));
      // Ustun soni haqiqiy shriftlar bilan — `seller_home_layout_test` (test shriftida so'z kengroq).
      expect(grid.items.length % grid.columns, 0, reason: 'full rows');
      final items = grid.items;
      expect(items.every((i) => i.count == 0), isTrue, reason: 'the new-order count lives on the Orders tab');
      // Pastki menyudagi bo'limlar (Buyurtmalar, TH AI, Xizmatlarim) to'rda yo'q.
      for (final tab in [_l.sellerCabinetNewOrders, _l.sellerHomeActiveOrders, _l.sellerV3KitTabServices]) {
        expect(_grid(tester), isNot(contains(tab)), reason: tab);
      }
      // Bir to'rda belgilar takrorlanmaydi; hamma karta — qalin glif rasmi
      // (2026-11-23: vazifalar — planshet, skaner — burchak qavslari ichida varaq).
      final images = [for (final i in items) i.image].whereType<String>().toList();
      expect(images, hasLength(items.length), reason: 'every card has a glyph image');
      expect(images.toSet().length, images.length, reason: 'no repeated glyph');
      expect(items[1].image, 'assets/images/glyphs/checklist.png');
      expect(items[4].image, 'assets/images/glyphs/phone_call.png');
      expect(images, isNot(contains('assets/images/glyphs/done_badge.png')), reason: 'a tick reads as "done"');
      await _close(tester);
    });

    testWidgets('no "Document scanner" card: the scanner lives in the header camera and "My files"', (tester) async {
      final scanner = FakeDocScanner();
      await _pump(
        tester,
        homeApi(orders: orders),
        _session(cabinet: cabinet),
        extra: [
          docScannerProvider.overrideWithValue(scanner),
          scannerAvailableProvider.overrideWith((ref) async => true),
        ],
      );
      expect(find.descendant(of: find.byType(ServiceGrid), matching: find.text(_l.navWorkspaceScanner)), findsNothing);
      expect(scanner.calls, isEmpty);
      await _close(tester);
    });

    testWidgets('cases: the Orders tab "Active" rule (first three) as plain rows — client · status, a thin track; '
        'a row opens the order (2026-11-28: no big step circles, no buttons)', (tester) async {
      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));

      final rows = find.byWidgetPredicate(
        (w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('seller-home-case-'),
      );
      expect(rows, findsNWidgets(3), reason: 'up to three plain rows');
      expect(find.byType(SellerCaseCard), findsNothing);
      expect(find.byType(CaseStepTrack), findsNothing);
      expect(find.widgetWithText(WideButton, _l.sellerWorkOpenChat), findsNothing);
      // "Faol" bilan bitta navbat: amal kutilayotgani (ishni boshlash) birinchi — holati ko'k.
      expect(find.descendant(of: rows.first, matching: find.textContaining(_l.sellerOrdersStartTitle)), findsOneWidget);
      expect(
        find.descendant(of: rows.at(1), matching: find.textContaining(_l.sellerWorkPhaseInProgress)),
        findsWidgets,
      );
      // Son — "Faol · N" bilan bir xil (ro'yxat to'liq yuklangan).
      expect(find.textContaining('${_l.sellerHomeInProgress}\u00A0·\u00A03'), findsOneWidget);

      await tester.ensureVisible(rows.first);
      await tester.tap(rows.first);
      await _frames(tester);
      expect(_opened(Routes.sellerOrder('mo-3')), findsOneWidget);
      await _close(tester);
    });

    testWidgets('links: "See all" → Orders (new / active), grid cards → their pages', (tester) async {
      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));
      await tester.tap(find.text(_l.sellerHomeSeeAll).first);
      await _frames(tester);
      expect(_opened(Routes.sellerRequestsAt(Routes.sectionNew)), findsOneWidget);
      await _close(tester);

      await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));
      final all = find.text(_l.sellerHomeSeeAll).last;
      await tester.ensureVisible(all);
      await tester.tap(all);
      await _frames(tester);
      expect(_opened(Routes.sellerRequestsAt(Routes.sectionActive)), findsOneWidget);
      await _close(tester);

      for (final (label, route) in [
        (_l.sellerClientsTitle, Routes.sellerClients),
        (_l.tasksTitle, Routes.sellerTasks),
        (_l.workspaceTitle, Routes.sellerFiles),
        (_l.docRequestsSellerMenu, Routes.sellerDocRequests),
        (_l.sellerHomeCalls, Routes.sellerCalls),
        (_l.recordingsMenu, Routes.recordings),
      ]) {
        await _pump(tester, homeApi(orders: orders), _session(cabinet: cabinet));
        final card = find.descendant(of: find.byType(ServiceGrid), matching: find.text(label));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await _frames(tester);
        expect(_opened(route), findsOneWidget, reason: label);
        await _close(tester);
      }
    });

    testWidgets('no answer waiting: no new-order section and no new-orders grid card', (tester) async {
      await _pump(tester, homeApi(orders: [homeWorkingOrder()]), _session());
      expect(find.byType(DecisionCard), findsNothing);
      expect(find.textContaining(_l.sellerCabinetNewOrders), findsNothing);
      expect(_grid(tester).first, _l.sellerClientsTitle);
      await _close(tester);
    });

    testWidgets('accept_orders off: the card is read-only (no buttons), the time stays', (tester) async {
      final closed = homeCabinetJson(newOrders: [homeCabinetOrder()], acceptOrders: false);
      await _pump(tester, homeApi(orders: orders), _session(cabinet: closed));
      final card = find.byType(DecisionCard);
      expect(card, findsOneWidget);
      final bar = tester.widget<StateBar>(find.descendant(of: card, matching: find.byType(StateBar)));
      expect(bar.title, _l.sellerKitReadOnlyTitle);
      expect(bar.time, isNotEmpty);
      expect(find.descendant(of: card, matching: find.byType(WideButton)), findsNothing);
      await _close(tester);
    });

    testWidgets('messages closed (secure_chat off): no "Open chat" on home — the paid row says "start" and opens it', (
      tester,
    ) async {
      final noChat = homeCabinetJson(secureChat: false);
      await _pump(tester, homeApi(orders: [homeWorkingOrder(), homePaidOrder()]), _session(cabinet: noChat));
      expect(find.widgetWithText(WideButton, _l.sellerWorkOpenChat), findsNothing);
      final start = find.textContaining(_l.sellerOrdersStartTitle);
      expect(start, findsOneWidget);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await _frames(tester);
      expect(_opened(Routes.sellerOrder('mo-3')), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a new advocate with no work: empty card and "Open my services" (the tab)', (tester) async {
      await _pump(tester, homeApi(), _session());
      expect(find.byType(DecisionCard), findsNothing);
      expect(find.text(_l.sellerHomeInProgress), findsOneWidget, reason: 'no count, no "See all"');
      // "Barchasi" faqat kalendar sarlavhasida (2026-11-23); ishlar bo'limida yo'q.
      expect(find.descendant(of: find.byType(SellerHomeCases), matching: find.text(_l.sellerHomeSeeAll)), findsNothing);
      expect(find.text(_l.sellerHomeEmptyTitle), findsOneWidget);
      expect(find.text(_l.sellerHomeEmptyText), findsOneWidget);
      final cta = find.text(_l.sellerHomeEmptyCta);
      await tester.ensureVisible(cta);
      await tester.tap(cta);
      await _frames(tester);
      expect(_opened(Routes.services), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a new order but no work yet: a short empty note without the button', (tester) async {
      final one = homeCabinetJson(newOrders: [homeCabinetOrder()]);
      await _pump(tester, homeApi(orders: [homeWaitingOrder()]), _session(cabinet: one));
      expect(find.byType(DecisionCard), findsOneWidget);
      expect(find.text(_l.sellerHomeEmptyWaitingText), findsOneWidget);
      expect(find.text(_l.sellerHomeEmptyCta), findsNothing);
      await _close(tester);
    });

    testWidgets('orders list error: the cases and results blocks each retry; AI and sections stay', (tester) async {
      final api = homeApi(ordersError: ApiError(500));
      await _pump(tester, api, _session());
      expect(find.text(_l.commonRetry), findsNWidgets(2));
      expect(
        find.descendant(of: find.byKey(const ValueKey('seller-stats-error')), matching: find.text(_l.commonRetry)),
        findsOneWidget,
      );
      expect(find.text(_l.sellerHomeSections), findsOneWidget);
      expect(find.byType(AiAskField), findsOneWidget);

      final before = api.count('GET /marketplace/me/orders');
      final retry = find.descendant(
        of: find.byKey(const ValueKey('seller-stats-error')),
        matching: find.text(_l.commonRetry),
      );
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await _frames(tester);
      expect(api.count('GET /marketplace/me/orders'), greaterThan(before), reason: 'the list is read again');
      await _close(tester);
    });
  });

  // Bitta eslatma (2026-11-23, web `RulesBanner` va guvohnoma eslatmasi):
  // qoidalar → guvohnoma; "Bo'limlar"dan oldin (javob kutayotgan buyurtmadan
  // keyin); bitta amal.
  group('home notice: rules first, then the licence', () {
    final cabinet = homeCabinetJson();
    Map<String, WorkRoute> rules(int pending) => {
      'GET /marketplace/service-rules': (_, _) => {
        'items': [
          for (var i = 0; i < pending; i++)
            {'id': 'r$i', 'title': 'Qoida $i', 'effective_at': '2026-11-10T00:00:00Z', 'accepted': false},
        ],
      },
    };
    Map<String, WorkRoute> practice(String status) => {
      'GET /marketplace/me/advocate-practice': (_, _) => {'verification_status': status},
    };

    testWidgets('pending rules: one card above the sections (after a waiting order); "Review" opens the sheet', (
      tester,
    ) async {
      await _pump(tester, homeApi(extra: {...rules(2), ...practice('not_submitted')}), _session(cabinet: cabinet));
      expect(_blocks(tester).take(3), ['ai', 'notice', 'grid']);
      expect(find.byKey(const ValueKey('seller-home-notice-rules')), findsOneWidget);
      expect(find.text(_l.sellerServicesCfgGateTitle(2)), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-home-notice-license')), findsNothing, reason: 'one notice at a time');
      await tester.tap(find.text(_l.sellerServicesCfgGateAction));
      await _frames(tester);
      expect(find.text('Qoida 0'), findsWidgets, reason: 'the rules sheet is open');
      await _close(tester);
    });

    testWidgets('no pending rules, licence not sent: the licence card opens the licence page', (tester) async {
      await _pump(tester, homeApi(extra: {...rules(0), ...practice('not_submitted')}), _session(cabinet: cabinet));
      expect(find.byKey(const ValueKey('seller-home-notice-license')), findsOneWidget);
      expect(find.text(_l.sellerCabinetPracticeNotSubmitted), findsOneWidget);
      await tester.tap(find.text(_l.sellerCabinetPracticeUpload));
      await _frames(tester);
      expect(_opened(Routes.license), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a returned licence says "Resubmit"; an approved one and a lawyer get nothing', (tester) async {
      await _pump(tester, homeApi(extra: practice('rejected')), _session(cabinet: cabinet));
      expect(find.text(_l.sellerCabinetPracticeRejected), findsOneWidget);
      expect(find.text(_l.sellerCabinetPracticeResubmit), findsOneWidget);
      await _close(tester);

      await _pump(tester, homeApi(extra: practice('approved')), _session(cabinet: cabinet));
      expect(find.byKey(const ValueKey('seller-home-notice-license')), findsNothing);
      expect(_blocks(tester), isNot(contains('notice')));
      await _close(tester);

      final api = homeApi(extra: practice('not_submitted'));
      await _pump(
        tester,
        api,
        _session(
          role: 'yurist',
          cabinet: homeCabinetJson(role: 'yurist'),
        ),
      );
      expect(_blocks(tester), isNot(contains('notice')));
      expect(api.count('GET /marketplace/me/advocate-practice'), 0, reason: 'a lawyer has no licence');
      await _close(tester);
    });

    testWidgets('not verified yet: no notice and no rules/licence requests', (tester) async {
      final api = homeApi(extra: {...rules(2), ...practice('not_submitted')});
      await _pump(tester, api, _session(limited: true, cabinet: homeCabinetJson(limited: true)));
      expect(_blocks(tester), isNot(contains('notice')));
      expect(api.count('GET /marketplace/service-rules'), 0);
      expect(api.count('GET /marketplace/me/advocate-practice'), 0);
      await _close(tester);
    });
  });

  group('approved lawyer (yurist)', () {
    // 2026-11-23: yuristda navbatdagi ish birinchi qatorda, keyin mijozlar, vazifalar va fayllar (6 ta).
    testWidgets('sections: urgent, document requests and my cases first; then clients, tasks and files', (
      tester,
    ) async {
      await _pump(tester, homeApi(), _session(role: 'yurist'));
      expect(_grid(tester), [
        _l.sellerKitMenuUrgent,
        _l.sellerKitMenuDocuments,
        _l.sellerWorkMyCases,
        _l.sellerClientsTitle,
        _l.tasksTitle,
        _l.workspaceTitle,
      ]);
      expect(find.text(_l.sellerCabinetQuickLicense), findsNothing);
      expect(find.text(_l.sellerCabinetQuickAchievements), findsNothing);
      await _close(tester);

      // Kartalar o'z sahifalarini ochadi (yuristniki).
      for (final (label, route) in [
        (_l.sellerKitMenuUrgent, Routes.sellerUrgentList),
        (_l.sellerKitMenuDocuments, Routes.sellerDocumentsList),
        (_l.sellerWorkMyCases, Routes.cases),
      ]) {
        await _pump(tester, homeApi(), _session(role: 'yurist'));
        final card = find.descendant(of: find.byType(ServiceGrid), matching: find.text(label));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await _frames(tester);
        expect(_opened(route), findsOneWidget, reason: label);
        await _close(tester);
      }
    });

    testWidgets('a section hidden by the role policy is not drawn; the next one takes its place', (tester) async {
      await _pump(tester, homeApi(), _session(role: 'yurist', hidden: const [PageIds.urgentJobs]));
      final grid = _grid(tester);
      expect(grid, isNot(contains(_l.sellerKitMenuUrgent)));
      expect(grid.length, 6, reason: 'two full rows');
      expect(grid.first, _l.sellerKitMenuDocuments);
      expect(grid.last, _l.docRequestsSellerMenu);
      await _close(tester);
    });
  });

  group('limited (not verified yet)', () {
    testWidgets('advocate: verify card (2 of 5 done, documents next) and the preparation sections', (tester) async {
      final api = homeApi();
      await _pump(tester, api, _session(limited: true));

      expect(find.text(_l.sellerHomeVerifyTitle), findsOneWidget);
      expect(find.text(_l.sellerHomeVerifyLead(2, 5)), findsOneWidget);
      final steps = tester.widget<VerticalSteps>(find.byType(VerticalSteps));
      expect(steps.current, 2);
      expect(steps.steps.map((s) => s.title), [
        _l.sellerCabinetStepProfile,
        _l.sellerProfileV3StepIdentity,
        _l.sellerCabinetStepDocuments,
        _l.sellerCabinetStepServices,
        _l.sellerHomeStepSetup,
      ]);
      expect(steps.steps[2].text, _l.sellerHomeStepDocumentsAdvocate);
      // Xizmatlarim — pastki menyuda, to'rda takrorlanmaydi (2026-11-28); ikki to'la qator — Profilim va Yordam.
      expect(_grid(tester), [
        _l.sellerCabinetQuickSchedule,
        _l.sellerCabinetQuickLicense,
        _l.sellerCabinetQuickExperience,
        _l.sellerCabinetQuickAchievements,
        _l.sellerHomeMyProfile,
        _l.commonSupport,
      ]);
      // Buyurtma bo'limlari, AI maydoni va natijalar yo'q; ish, AI va reyting so'rovlari yuborilmaydi.
      expect(find.byType(DecisionCard), findsNothing);
      expect(find.text(_l.sellerHomeInProgress), findsNothing);
      expect(find.byType(AiAskField), findsNothing);
      expect(find.byType(SellerStatsSection), findsNothing);
      expect(_blocks(tester), ['verify', 'grid']);
      expect(api.calls, isNot(contains('GET /marketplace/me/orders')));
      expect(api.calls, isNot(contains('GET /orders')));
      expect(api.calls, isNot(contains('GET /api/ai/capabilities')));
      expect(api.calls, isNot(contains('GET /marketplace/me/rating')));
      // Eski kartalar yo'q.
      expect(find.text(_l.sellerCabinetPendingTitle), findsNothing);
      expect(find.text(_l.sellerCabinetStatusTitle), findsNothing);

      final go = find.widgetWithText(WideButton, _l.commonContinue);
      await tester.tap(go);
      await _frames(tester);
      expect(_opened(Routes.onboarding), findsOneWidget);
      await _close(tester);
    });

    testWidgets('lawyer: done steps first, then the next; diploma hint; preparation cards in full rows', (
      tester,
    ) async {
      final api = homeApi(progress: homeProgressJson(done: {'profile', 'services'}));
      await _pump(tester, api, _session(role: 'yurist', limited: true));
      final steps = tester.widget<VerticalSteps>(find.byType(VerticalSteps));
      // Nomlar "Tasdiqdan o'tish" sahifasi bilan bitta qoida (`onboardingStepLabel`).
      expect(steps.steps.map((s) => s.title), [
        _l.sellerCabinetStepProfile,
        _l.sellerCabinetStepServices,
        _l.sellerProfileV3StepIdentity,
        _l.sellerCabinetStepDocuments,
        _l.sellerHomeStepSetup,
      ]);
      expect(steps.current, 2);
      expect(steps.steps[2].text, _l.sellerHomeStepIdentityText);
      // Bitta to'la qator; Xizmatlarim — pastki menyuda (2026-11-28).
      expect(_grid(tester), [_l.sellerCabinetQuickSchedule, _l.sellerCabinetQuickExperience, _l.sellerHomeMyProfile]);
      await _close(tester);
    });

    testWidgets('all steps done: "Submit for review" → POST submit → "Under review", no button', (tester) async {
      final api = homeApi(
        progress: homeProgressJson(done: {'profile', 'identity', 'documents', 'services', 'pricing'}),
      );
      await _pump(tester, api, _session(limited: true));
      expect(find.text(_l.sellerHomeVerifyReadyLead), findsOneWidget);
      expect(find.text(_l.commonContinue), findsNothing);

      await tester.tap(find.widgetWithText(WideButton, _l.sellerCabinetSubmit));
      await _frames(tester);
      expect(api.count('POST /seller-onboarding/submit'), 1);
      // "Ariza yuborildi" oynasi (15-band): nishon va "Ajoyib!"; ortida karta allaqachon "Tekshiruvda".
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(_l.sellerCabinetSubmitDoneTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('process-done-button')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(_l.sellerCabinetSubmitDoneTitle), findsNothing);
      expect(find.text(_l.sellerHomeVerifySubmittedTitle), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.sellerCabinetSubmit), findsNothing);
      await _close(tester);
    });

    testWidgets('a 422 on submit says which steps are missing and reloads the list', (tester) async {
      final api = homeApi(
        progress: homeProgressJson(done: {'profile', 'identity', 'documents', 'services', 'pricing'}),
        extra: {'POST /seller-onboarding/submit': (_, _) => throw ApiError(422)},
      );
      await _pump(tester, api, _session(limited: true));
      await tester.tap(find.widgetWithText(WideButton, _l.sellerCabinetSubmit));
      await _frames(tester);
      expect(find.text(_l.sellerCabinetSubmitIncomplete), findsOneWidget);
      expect(api.count('GET /seller-onboarding/progress'), 2, reason: 'reloaded after 422');
      expect(find.text(_l.sellerHomeVerifySubmittedTitle), findsNothing);
      await _close(tester);
    });

    testWidgets('submitted earlier (server status): "Under review", no button', (tester) async {
      final api = homeApi(
        progress: homeProgressJson(
          done: {'profile', 'identity', 'documents', 'services', 'pricing'},
          status: 'submitted',
        ),
      );
      await _pump(tester, api, _session(limited: true));
      expect(find.text(_l.sellerHomeVerifySubmittedTitle), findsOneWidget);
      expect(find.text(_l.sellerHomeVerifySubmittedLead), findsOneWidget);
      expect(find.byType(WideButton), findsNothing);
      await _close(tester);
    });

    testWidgets('changes requested: the reason in Uzbek only, never a code; "Continue"', (tester) async {
      const reason = "Diplom nusxasi o'qilmaydi — qayta yuklang";
      Map<String, dynamic> cabinet(String r) =>
          homeCabinetJson(limited: true, limitedReason: r, verification: const {'status': 'changes_requested'});
      await _pump(tester, homeApi(), _session(limited: true, cabinet: cabinet(reason)));
      expect(find.text(_l.sellerHomeVerifyChangesTitle), findsOneWidget);
      expect(find.text(_l.sellerCabinetLimitedReason(reason)), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.commonContinue), findsOneWidget);
      await _close(tester);

      final ru = lookupAppLocalizations(const Locale('ru'));
      await _pump(tester, homeApi(), _session(limited: true, cabinet: cabinet(reason)), locale: const Locale('ru'));
      expect(find.text(ru.sellerHomeVerifyChangesTitle), findsOneWidget);
      expect(find.textContaining('Diplom'), findsNothing, reason: 'the Uzbek server text is not shown in Russian');
      await _close(tester);

      await _pump(tester, homeApi(), _session(limited: true, cabinet: cabinet('seller_changes_requested')));
      expect(find.textContaining('seller_changes_requested'), findsNothing);
      await _close(tester);
    });

    testWidgets('onboarding list error: inline retry inside the card', (tester) async {
      final api = homeApi(extra: {'GET /seller-onboarding/progress': (_, _) => throw ApiError(500)});
      await _pump(tester, api, _session(limited: true));
      expect(find.text(_l.commonRetry), findsOneWidget);
      expect(find.text(_l.sellerHomeSections), findsOneWidget, reason: 'the grid still renders');
      await _close(tester);
    });
  });

  group('cabinet refresh errors', () {
    testWidgets('a failed reload on open is reported while the cached cabinet stays', (tester) async {
      await _pump(tester, homeApi(), _session(reloadError: ApiError(500)));
      expect(find.text(_l.commonServerError), findsOneWidget, reason: 'not "no internet"');
      expect(find.text(_l.sellerHomeSections), findsOneWidget);
      await _close(tester);
    });

    testWidgets('pull-to-refresh failure shows the error', (tester) async {
      await _pump(tester, homeApi(), _session(reloadError: ApiError(503), okReloads: 1), size: const Size(430, 900));
      expect(find.text(_l.commonServiceUnavailable), findsNothing, reason: 'the reload on open succeeded');

      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await _frames(tester, 14);
      expect(find.text(_l.commonServiceUnavailable), findsOneWidget);
      await _close(tester);
    });
  });

  group('view-model', () {
    SellerOrder order(Map<String, dynamic> j) => SellerOrder.fromJson(j);

    test('lawyer track step (one rule with the Orders tab): paid → Start, in progress → Work, waiting → Accept', () {
      expect(SellerOrderCase.of(order(homePaidOrder())).step, 2);
      expect(SellerOrderCase.of(order(homeWorkingOrder())).step, 3);
      expect(SellerOrderCase.of(order(homeWaitingOrder())).step, 1);
      expect(SellerOrderCase.of(order({...homeWorkingOrder(), 'status': 'completed'})).step, 4);
      expect(SellerOrderCase.of(order({...homeWorkingOrder(), 'status': 'rated'})).kind, SellerOrderKind.rated);
    });

    test('cases in progress = the "Active" list: no waiting, no closed; action first, then nearest due', () {
      final list = activeOrderCases([
        order(homeWaitingOrder()),
        order(homePaidOrder(id: 'a', due: const Duration(days: 9))),
        order({...homeWorkingOrder(id: 'b'), 'expected_completed_at': null}),
        order(homeWorkingOrder(id: 'c', due: const Duration(days: 1))),
        order({...homeWorkingOrder(id: 'd'), 'status': 'completed'}),
        order({...homeWorkingOrder(id: 'e'), 'status': 'cancelled'}),
      ], 'me');
      expect(list.map((c) => c.order.id), ['a', 'c', 'b']);
    });

    test('sections: limited advocate 6, limited lawyer 3, approved advocate 6, approved lawyer 6', () {
      // Tasdiqlanmagan: Xizmatlarim to'rda yo'q — pastki menyuda (2026-11-28 UI/UX audit).
      expect(sellerHomeSections(homeSessionState(limited: true)), [
        SellerHomeSection.schedule,
        SellerHomeSection.license,
        SellerHomeSection.experience,
        SellerHomeSection.achievements,
        SellerHomeSection.profile,
        SellerHomeSection.support,
      ]);
      expect(sellerHomeSections(homeSessionState(role: 'yurist', limited: true)), [
        SellerHomeSection.schedule,
        SellerHomeSection.experience,
        SellerHomeSection.profile,
      ]);
      // 2026-11-23: tasdiqlangan hisob — kundalik ish bo'limlari (2 × 3, egasi: "6 ta bo'lim qolsin").
      expect(sellerHomeSections(homeSessionState()), [
        SellerHomeSection.clients,
        SellerHomeSection.tasks,
        SellerHomeSection.files,
        SellerHomeSection.docRequests,
        SellerHomeSection.calls,
        SellerHomeSection.recordings,
      ]);
      expect(sellerHomeSections(homeSessionState(role: 'yurist')), [
        SellerHomeSection.urgent,
        SellerHomeSection.documents,
        SellerHomeSection.cases,
        SellerHomeSection.clients,
        SellerHomeSection.tasks,
        SellerHomeSection.files,
      ]);
      // Boshqa joyda turganlar to'rda yo'q: kalendar, skaner (va pastki menyudagilar).
      for (final s in [homeSessionState(), homeSessionState(role: 'yurist')]) {
        // Katta ustun soni — to'ldiruvchilar ham qo'shiladi: butun navbat tekshiriladi.
        final all = sellerHomeSections(s, columns: 50);
        for (final dup in [
          SellerHomeSection.calendar,
          SellerHomeSection.scanner,
          SellerHomeSection.services,
          SellerHomeSection.meetings,
        ]) {
          expect(all, isNot(contains(dup)), reason: '$dup');
        }
      }
      // Tor ekran (2 ustun): qatorlar baribir to'liq.
      expect(sellerHomeSections(homeSessionState(role: 'yurist', limited: true), columns: 2), [
        SellerHomeSection.schedule,
        SellerHomeSection.experience,
        SellerHomeSection.profile,
        SellerHomeSection.support,
      ]);
      // 2 ustunda ham 6 ta — uch to'liq qator.
      expect(sellerHomeSections(homeSessionState(role: 'yurist'), columns: 2), hasLength(6));
      expect(sellerHomeSections(homeSessionState(), columns: 2), hasLength(6));
      // Advokat tashkiloti egasi: ishlar va Tashkilot oldinda (siyosat ochgani).
      final org = sellerHomeSections(
        homeSessionState(hidden: const [PageIds.opportunities, PageIds.urgentJobs, PageIds.lawyerDocumentRequests]),
      );
      expect(org, [
        SellerHomeSection.cases,
        SellerHomeSection.organization,
        SellerHomeSection.clients,
        SellerHomeSection.tasks,
        SellerHomeSection.files,
        SellerHomeSection.docRequests,
      ]);
      // Yuristda Tashkilot yo'q, advokatda Shablonlar yo'q (router qoidasi).
      expect(
        sellerHomeSections(homeSessionState(role: 'yurist'), columns: 0),
        isNot(contains(SellerHomeSection.organization)),
      );
      expect(sellerHomeSections(homeSessionState(), columns: 0), isNot(contains(SellerHomeSection.templates)));
      // Qo'ng'iroq huquqi yo'q bo'lsa ham "Qo'ng'iroqlar" (tarix) turadi — `meetings.manage` shart emas
      // (2026-11-23, egasi: bosh sahifada "Uchrashuvlar" o'rnida "Qo'ng'iroqlar").
      final noCalls = homeSessionState(
        cabinet: {
          ...homeCabinetJson(),
          'available_actions': {'accept_orders': true, 'secure_chat': true, 'calls': false},
        },
      );
      expect(sellerHomeSections(noCalls), contains(SellerHomeSection.calls));
      expect(sellerHomeSections(noCalls), isNot(contains(SellerHomeSection.meetings)));
      expect(sellerHomeSections(noCalls), hasLength(6));
      // Siyosat yuklanmoqda: rolga sezgir bo'limlar yashirin (yurist — 6 ta).
      final loading = homeSessionState(role: 'yurist');
      final pending = sellerHomeSections(loading.copyWith(policy: const RolePolicyState.loading()));
      expect(pending, isNot(contains(SellerHomeSection.urgent)));
      expect(pending.length % 3, 0);
    });

    test('verify stage: steps → ready → submitted; changes win; done steps first', () {
      OnboardingProgress p(Set<String> done, [String status = 'in_progress']) =>
          OnboardingProgress.fromJson(homeProgressJson(done: done, status: status));
      final all = {'profile', 'identity', 'documents', 'services', 'pricing'};
      expect(SellerVerifyView.of(p({'profile'})).stage, SellerVerifyStage.steps);
      expect(SellerVerifyView.of(p(all)).stage, SellerVerifyStage.ready);
      expect(SellerVerifyView.of(p(all), submitted: 'submitted').stage, SellerVerifyStage.submitted);
      expect(SellerVerifyView.of(p(all, 'pending_review')).stage, SellerVerifyStage.submitted);
      expect(SellerVerifyView.of(p(all), verificationStatus: 'pending').stage, SellerVerifyStage.ready);
      expect(
        SellerVerifyView.of(p(all), verificationStatus: 'changes_requested', submitted: 'submitted').stage,
        SellerVerifyStage.changes,
      );
      final v = SellerVerifyView.of(p({'services', 'profile'}));
      expect(v.steps.map((s) => s.key), ['profile', 'services', 'identity', 'documents', 'pricing']);
      expect(v.current, 2);
      expect((v.done, v.total), (2, 5));
    });
  });

  // 2026-11-24: tanishtiruv (robot) nishonlari — bloklar o'z kalitlari bilan o'raladi, sahifadagilari yoziladi;
  // widget testlarida tanishtiruv o'chiq (sahifa bosiladi, oyna chiqmaydi). Oqimning o'zi —
  // `test/features/seller/home/seller_home_tour_test.dart`.
  group('home tour targets', () {
    Finder keyed(String label) => find.byWidgetPredicate((w) => w.key is GlobalKey && '${w.key}'.endsWith(' $label]'));

    testWidgets('verified: TH AI, sections and calendar are tour targets; no sheet in widget tests', (tester) async {
      await _pump(tester, homeApi(), _session(cabinet: homeCabinetJson()));
      for (final label in ['seller-tour-ai', 'seller-tour-sections', 'seller-tour-calendar']) {
        expect(keyed(label), findsOneWidget, reason: label);
      }
      expect(keyed('seller-tour-verify'), findsNothing);
      expect(find.descendant(of: keyed('seller-tour-ai'), matching: find.byType(AiAskField)), findsOneWidget);
      expect(find.descendant(of: keyed('seller-tour-sections'), matching: find.byType(ServiceGrid)), findsOneWidget);
      // Tanishtiruv testlarda o'chiq: oyna yo'q, sahifa bosiladi.
      await _frames(tester, 20);
      expect(find.byType(RobotSheet), findsNothing);
      final ignore = tester.widgetList<IgnorePointer>(
        find.ancestor(of: find.byType(ListView).first, matching: find.byType(IgnorePointer)),
      );
      expect(ignore.any((w) => w.ignoring), isFalse);
      await _close(tester);
    });

    testWidgets('TH AI denied: no AI target; limited: only the verify card and the sections', (tester) async {
      await _pump(tester, homeApi(extra: _aiDenied), _session());
      expect(keyed('seller-tour-ai'), findsNothing);
      expect(keyed('seller-tour-sections'), findsOneWidget);
      await _close(tester);

      await _pump(tester, homeApi(progress: homeProgressJson()), _session(limited: true));
      expect(keyed('seller-tour-verify'), findsOneWidget);
      expect(keyed('seller-tour-sections'), findsOneWidget);
      for (final gone in ['seller-tour-ai', 'seller-tour-calendar']) {
        expect(keyed(gone), findsNothing, reason: gone);
      }
      await _close(tester);
    });
  });
}
