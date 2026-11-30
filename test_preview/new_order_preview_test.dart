// Yangi buyurtma oynasi (egasi tanlovi «3», 2026-11-21) — ko'rinish:
//   flutter test test_preview/new_order_preview_test.dart
//   → build/previews/new_order_*.png
//
// Haqiqiy qatlam (`NewOrderAlertHost`) advokat bosh sahifasi ustida (router,
// qobiq, `CabinetScreen` — soxta API bilan): A — tasdiqlangan v3 "Yangi
// buyurtma" kartasi oynada (tavsiya, ilovada shu), B — markazda katta sanoq
// halqasi (faqat ko'rinish: `variants/new_order/`). Holatlar: 5 daqiqadan
// kam (qizil, eslatma), qabul qilindi, boshqa joyda hal bo'ldi, taklif va
// "yana 2 ta", qo'ng'iroq paytidagi banner, Tezkor so'rov xabari, qaytarib
// olingan buyurtma (2026-11-21, `new_order_revoked*.png`); tor/keng ekran,
// 4 til, katta matn, qorong'i tema. Tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_alert_host.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_pill.dart';
import 'package:tezkor_himoya_app/features/shell/ui/seller_shell.dart';

import '../test/features/seller/home/seller_home_fixtures.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';
import 'variants/new_order/new_order_ring_sheet.dart';

const _id = 'mo-new';

/// Yangi kelgan buyurtma (bosh sahifadagi kartadagidek ma'lumot).
AnswerItem _item({
  Duration left = const Duration(minutes: 29, seconds: 41),
  AnswerSource source = AnswerSource.assignment,
  String client = 'Sardor Aliyev',
}) {
  final due = DateTime.now().toUtc().add(left);
  return AnswerItem(
    id: _id,
    source: source,
    title: "Ajrashish bo'yicha maslahat",
    question: homeQuestion,
    clientName: client,
    deadlineAt: due,
    cabinet: CabinetOrder(
      id: _id,
      title: '',
      serviceName: "Ajrashish bo'yicha maslahat",
      status: 'assigned',
      region: '',
      createdAt: null,
      deadlineAt: due,
      source: 'marketplace',
      workId: 'MP-20261121-0541',
    ),
  );
}

NewOrderAlertState _state(
  AnswerItem item, {
  NewOrderReason reason = NewOrderReason.arrived,
  int? minutes,
  int others = 0,
  bool gone = false,
  NewOrderView view = NewOrderView.sheet,
  NewWorkNotice? notice,
}) => NewOrderAlertState(
  current: NewOrderAlert(item: item, reason: reason, at: DateTime.now().toUtc(), minutesLeft: minutes, confirmed: true),
  others: others,
  gone: gone,
  view: view,
  notice: notice,
);

/// Holati qotirilgan kontroller (oyna nima ko'rsatishini test belgilaydi).
class _FixedAlerts extends NewOrderAlertController {
  _FixedAlerts(this._fixed);

  final NewOrderAlertState _fixed;

  @override
  NewOrderAlertState build() => _fixed;

  @override
  void shown(String id) {}

  @override
  void closed(String id) {}

  @override
  void skip(String id) {}

  @override
  void expand(String id) {}

  @override
  void clearNotice() {}
}

class _FixedAnswers extends AnswerController {
  _FixedAnswers(this._fixed);

  final AnswerState _fixed;

  @override
  AnswerState build() => _fixed;
}

/// Qo'ng'iroq sahifasi o'rnida (faqat ko'rinish uchun fon): qorong'i, ism va vaqt.
class _CallStandIn extends StatelessWidget {
  const _CallStandIn();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Qo'ng'iroq ekranidagidek: shaffof AppBar (o'rtada ism va vaqt, o'ngda
    // yozib olish tugmasi), ostida "yozib olinmoqda" kapsulasi.
    return Scaffold(
      backgroundColor: const Color(0xFF101318),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Column(
          children: [
            Text('Aziz Karimov', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
            Text('03:12', style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70)),
          ],
        ),
        actions: [
          SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white70, width: 2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Color(0xFFE5484D), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text('Yozilmoqda · 01:23', style: theme.textTheme.labelLarge?.copyWith(color: Colors.white)),
                ],
              ),
            ),
            const Spacer(),
            const CircleAvatar(radius: 48, child: Text('AK')),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}

/// B variant oynasini ochib qo'yadigan qatlam (A dagi host kabi sozlamalar).
class _RingHost extends StatefulWidget {
  const _RingHost({required this.nav, required this.item, required this.child});

  final GlobalKey<NavigatorState> nav;
  final AnswerItem item;
  final Widget child;

  @override
  State<_RingHost> createState() => _RingHostState();
}

class _RingHostState extends State<_RingHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = widget.nav.currentState;
      if (nav == null) return;
      final context = nav.context;
      final theme = Theme.of(context);
      nav.push(
        ModalBottomSheetRoute<void>(
          builder: (_) => NewOrderRingSheet(item: widget.item),
          capturedThemes: InheritedTheme.capture(from: context, to: context),
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          // B — oq oyna (oq "Rad etish" tugmasi), savol kulrang qutida.
          backgroundColor: theme.colorScheme.surface,
          barrierLabel: 'scrim',
          modalBarrierColor: theme.bottomSheetTheme.modalBarrierColor,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Blank extends StatelessWidget {
  const _Blank(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)));
}

GoRouter _router(GlobalKey<NavigatorState> nav, {bool call = false}) => GoRouter(
  navigatorKey: nav,
  initialLocation: call ? '/call-stand-in' : Routes.cabinet,
  routes: [
    GoRoute(path: '/call-stand-in', builder: (_, _) => const _CallStandIn()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => SellerShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.cabinet, builder: (_, _) => const CabinetScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerRequests, builder: (_, _) => const _Blank('Buyurtmalar'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.services, builder: (_, _) => const _Blank('Xizmatlarim'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerProfile, builder: (_, _) => const _Blank('Profil'))],
        ),
      ],
    ),
  ],
);

Future<void> _capture(
  WidgetTester tester,
  String name, {
  required NewOrderAlertState state,
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 852),
  double textScale = 1,
  AnswerState answers = const AnswerState(),
  bool ring = false,
  bool call = false,
  String role = 'advokat',
  Duration wait = Duration.zero,
}) async {
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
    addTearDown(() => Intl.defaultLocale = null);
  }
  final nav = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  final cabinet = homeCabinetJson(role: role, newOrders: [homeCabinetOrder()]);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(homeApi(orders: [homeWaitingOrder(), homeWorkingOrder(), homePaidOrder()])),
        sessionProvider.overrideWith(() => HomeSession(homeSessionState(role: role, cabinet: cabinet))),
        for (final o in basePreviewOverrides().skip(1)) o,
        newOrderAlertProvider.overrideWith(() => _FixedAlerts(state)),
        answerProvider.overrideWith(() => _FixedAnswers(answers)),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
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
        routerConfig: _router(nav, call: call),
        builder: (context, child) => RepaintBoundary(
          key: boundary,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: ring
                ? _RingHost(nav: nav, item: state.current!.item, child: child!)
                : NewOrderAlertHost(navigatorKey: nav, child: child!),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 150));
  }
  if (wait > Duration.zero) {
    await tester.pump(wait);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
  final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final file = File('build/previews/new_order_$name.png');
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  // Sanoq va belgilar taymerlari to'xtaydi.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('A (tavsiya) va B variantlar — 393 pt, o\'zbekcha', (tester) async {
    await _capture(tester, 'a_393', state: _state(_item()));
    await _capture(tester, 'b_393', state: _state(_item()), ring: true);
  });

  testWidgets('A — tor/keng ekran, 4 til, katta matn, qorong\'i', (tester) async {
    await _capture(
      tester,
      'a_320_ru_x13',
      state: _state(_item()),
      lang: 'ru',
      size: const Size(320, 640),
      textScale: 1.3,
    );
    await _capture(tester, 'a_320_uz_x2', state: _state(_item()), size: const Size(320, 640), textScale: 2);
    await _capture(tester, 'a_375_cyrl', state: _state(_item()), lang: 'uz_Cyrl', size: const Size(375, 667));
    await _capture(tester, 'a_430_en', state: _state(_item()), lang: 'en', size: const Size(430, 932));
    await _capture(tester, 'a_393_latn_x13', state: _state(_item()), lang: 'uz_Latn', textScale: 1.3);
    await _capture(tester, 'a_dark', state: _state(_item()), dark: true);
  });

  testWidgets('A — holatlar: eslatma (qizil), qabul qilindi, boshqa joyda hal bo\'ldi, taklif va "yana 2 ta"', (
    tester,
  ) async {
    await _capture(
      tester,
      'a_late',
      state: _state(_item(left: const Duration(minutes: 4, seconds: 12)), reason: NewOrderReason.reminder, minutes: 5),
    );
    final item = _item();
    await _capture(
      tester,
      'a_accepted',
      state: _state(item),
      answers: AnswerState(
        outcomes: {_id: AnswerOutcome.accepted},
        answeredAt: {_id: DateTime.now().toUtc()},
        deadlines: {_id: item.deadlineAt},
      ),
    );
    await _capture(tester, 'a_gone', state: _state(_item(), gone: true));
    await _capture(
      tester,
      'a_offer',
      state: _state(_item(source: AnswerSource.offer, client: ''), others: 2),
      // Takliflar oddiy advokatda rol siyosati bilan yopiq — yurist.
      role: 'yurist',
    );
  });

  // 2026-11-21 (MOBILE §8): call-markaz buyurtmani boshqa advokatga o'tkazdi —
  // oyna sababni aytadi, javob tugmalarisiz (~3 s dan keyin o'zi yopiladi).
  testWidgets('A — qaytarib olindi: 393 uz, 320 ru ×1,3, 375 kirill, 430 en ×2, qorong\'i', (tester) async {
    final revoked = AnswerState(revoked: {_id: DateTime.now().toUtc()});
    await _capture(tester, 'revoked', state: _state(_item(), gone: true), answers: revoked);
    await _capture(
      tester,
      'revoked_320_ru_x13',
      state: _state(_item(), gone: true),
      answers: revoked,
      lang: 'ru',
      size: const Size(320, 640),
      textScale: 1.3,
    );
    await _capture(
      tester,
      'revoked_375_cyrl',
      state: _state(_item(), gone: true),
      answers: revoked,
      lang: 'uz_Cyrl',
      size: const Size(375, 667),
    );
    await _capture(
      tester,
      'revoked_430_en_x2',
      state: _state(_item(), gone: true),
      answers: revoked,
      lang: 'en',
      size: const Size(430, 932),
      textScale: 2,
    );
    await _capture(tester, 'revoked_dark', state: _state(_item(), gone: true), answers: revoked, dark: true);
  });

  testWidgets('qo\'ng\'iroq paytida banner va Tezkor so\'rov xabari', (tester) async {
    await _capture(tester, 'banner_call', state: _state(_item(), view: NewOrderView.banner), call: true);
    await _capture(
      tester,
      'banner_call_320_ru_x2',
      state: _state(_item(), view: NewOrderView.banner),
      call: true,
      lang: 'ru',
      size: const Size(320, 640),
      textScale: 2,
    );
    // 8 s dan keyin — chap yuqoridagi kichik kapsula (sarlavha va REC ochiq).
    await _capture(
      tester,
      'pill_call',
      state: _state(_item(), view: NewOrderView.banner),
      call: true,
      wait: NewOrderPill.collapseAfter,
    );
    await _capture(
      tester,
      'pill_call_320_ru_x2',
      state: _state(_item(), view: NewOrderView.banner),
      call: true,
      lang: 'ru',
      size: const Size(320, 640),
      textScale: 2,
      wait: NewOrderPill.collapseAfter,
    );
    await _capture(
      tester,
      'notice_urgent',
      state: NewOrderAlertState(
        notice: NewWorkNotice(kind: NewWorkKind.urgent, at: DateTime.now().toUtc(), recordId: 'u-1'),
      ),
    );
  });
}
