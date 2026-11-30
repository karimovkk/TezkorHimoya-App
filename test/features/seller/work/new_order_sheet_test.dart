import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_cue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_alert_host.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_banner.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_pill.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_sheet.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'work_fakes.dart';
import 'work_layout_harness.dart' show expectWorkWhole, layoutLangs, layoutScales, layoutWidths;

// Yangi buyurtma oynasi (egasi tanlovi «3», 2026-11-21) — haqiqiy qatlam
// (`NewOrderAlertHost`) ildiz navigatorida pastki oyna ochadi: 320–430 pt ×
// uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2 — hech narsa "…" bilan
// kesilmaydi, so'z bo'linmaydi, toshmaydi, javob tugmalari ≥ 48 pt va doim
// ko'rinadi (kichik ekranda — yopishgan panelda). Bosishlar, banner, xabar,
// fon va ochiq buyurtma sahifasi qoidalari; haqiqiy kontroller bilan oqim.

const _id = 'mo-new';
const _question =
    "Turmush o'rtog'im bilan ajrashmoqchimiz. Ikki farzandimiz bor, uy ikkimizning nomimizda. "
    "Bolalar kim bilan qoladi va uy qanday bo'linadi — shu bo'yicha maslahat kerak.";

AnswerItem _item({AnswerSource source = AnswerSource.assignment, Duration left = const Duration(minutes: 29)}) {
  final due = DateTime.now().toUtc().add(left);
  return AnswerItem(
    id: _id,
    source: source,
    title: "Ajrashish bo'yicha maslahat",
    question: _question,
    clientName: 'Sardor Aliyev',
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
  NewOrderView view = NewOrderView.sheet,
  int others = 0,
  bool gone = false,
  NewWorkNotice? notice,
}) => NewOrderAlertState(
  current: NewOrderAlert(item: item, reason: NewOrderReason.arrived, at: DateTime.now().toUtc(), confirmed: true),
  view: view,
  others: others,
  gone: gone,
  notice: notice,
);

/// Holatini test belgilaydigan kontroller; qatlam chaqiruvlari yoziladi.
class _Alerts extends NewOrderAlertController {
  _Alerts(this._initial);

  final NewOrderAlertState _initial;
  final calls = <String>[];

  @override
  NewOrderAlertState build() => _initial;

  /// Yangi holat; qo'ng'iroq sahifasi turganda — haqiqiy kontrollerdek banner.
  void put(NewOrderAlertState s) => state = callScreen && s.current != null
      ? NewOrderAlertState(current: s.current, view: NewOrderView.banner, others: s.others, notice: s.notice)
      : s;

  @override
  void shown(String id) => calls.add('shown $id');

  @override
  void closed(String id) {
    calls.add('closed $id');
    state = NewOrderAlertState.idle;
  }

  @override
  void skip(String id) {
    calls.add('skip $id');
    state = NewOrderAlertState.idle;
  }

  @override
  void expand(String id) {
    calls.add('expand $id');
    state = NewOrderAlertState(current: state.current, others: state.others);
  }

  @override
  void clearNotice() {
    calls.add('clearNotice');
    state = NewOrderAlertState(current: state.current, view: state.view, others: state.others);
  }

  /// Haqiqiy kontrollerdek: qo'ng'iroq sahifasi — banner (faqat o'zgarganda yoziladi).
  bool callScreen = false;

  @override
  void setCallScreen(bool on) {
    if (callScreen == on) return;
    callScreen = on;
    calls.add('call $on');
    state = NewOrderAlertState(
      current: state.current,
      view: on ? NewOrderView.banner : NewOrderView.sheet,
      others: state.others,
    );
  }
}

class _Answers extends AnswerController {
  _Answers(this._fixed);

  final AnswerState _fixed;

  @override
  AnswerState build() => _fixed;
}

/// Navbatchi yurist: rol siyosati hech narsani yopmagan (takliflarga ham javob beradi).
class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-seller', 'role': 'yurist', 'name': 'Dilnoza Rahimova'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: SellerAccess.fromJson(const {
      'account_status': 'active',
      'limited_access': false,
      'available_actions': {'accept_orders': true},
    }),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast(sync: true);

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cue implements NewOrderCue {
  final played = <NewOrderCueKind>[];

  @override
  Future<void> play(NewOrderCueKind kind) async => played.add(kind);
}

class _Page extends StatelessWidget {
  const _Page(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('page:$name')));
}

/// Ilovadagidek: router (ildiz navigatori — [GoRouter.navigatorKey]) va
/// uning ustida `MaterialApp.router(builder:)` ichidagi qatlam.
Future<GoRouter> _pump(
  WidgetTester tester, {
  required List<Override> overrides,
  double width = 393,
  double height = 852,
  String lang = 'uz',
  double scale = 1,
  String initial = '/home',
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
  final nav = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: nav,
    initialLocation: initial,
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const _Page('home')),
      GoRoute(path: '/s/requests/orders/:id', builder: (_, s) => _Page('order:${s.pathParameters['id']}')),
      GoRoute(path: '/s/requests/offers/:id', builder: (_, s) => _Page('offer:${s.pathParameters['id']}')),
      GoRoute(path: '/s/requests', builder: (_, s) => _Page('requests:${s.uri.query}')),
      GoRoute(path: '/s/requests/urgent/:id', builder: (_, s) => _Page('urgent:${s.pathParameters['id']}')),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(_Session.new), ...overrides],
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: NewOrderAlertHost(navigatorKey: nav, child: child!),
        ),
      ),
    ),
  );
  await _frames(tester);
  return router;
}

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void _tapSize(WidgetTester tester, Finder f, String where) {
  final box = tester.getSize(f);
  expect(box.height, greaterThanOrEqualTo(48), reason: '$where: ${f.describeMatch(Plurality.one)} ≥ 48 pt');
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('oyna: 320–430 pt × 4 til × matn ×1/1,3/2 — butun, toshmaydi, javob doim ko\'rinadi', (tester) async {
    var checked = 0;
    for (final width in layoutWidths) {
      for (final lang in layoutLangs) {
        for (final scale in layoutScales) {
          final where = '$width/$lang/×$scale';
          final alerts = _Alerts(_state(_item(), others: 2));
          final l = await AppLocalizations.delegate.load(previewLocale(lang));
          await _pump(
            tester,
            overrides: [newOrderAlertProvider.overrideWith(() => alerts)],
            width: width,
            height: width < 375 ? 640 : (width < 393 ? 667 : 852),
            lang: lang,
            scale: scale,
          );
          expect(find.byType(NewOrderSheet), findsOneWidget, reason: where);
          expect(alerts.calls, ['shown $_id'], reason: where);
          expectWorkWhole(tester, where);
          final accept = find.widgetWithText(FilledButton, l.sellerWorkAccept);
          final decline = find.widgetWithText(OutlinedButton, l.sellerWorkDecline);
          final later = find.widgetWithText(TextButton, l.newOrderLater);
          for (final f in [accept, decline, later]) {
            expect(f, findsOneWidget, reason: where);
            _tapSize(tester, f, where);
            // Surmasdan ko'rinadi: ekran ichida.
            expect(
              tester.getRect(f).bottom,
              lessThanOrEqualTo(tester.view.physicalSize.height / 3 + 0.5),
              reason: where,
            );
          }
          // Muddat ("Javob bering · mm:ss") ham doim ekranda — bitta joyda
          // (ixcham rejimda u tugmalar ustidagi panelda).
          final clock = find.text(l.sellerKitAnswerNow);
          expect(clock, findsOneWidget, reason: '$where: the deadline is shown once');
          final r = tester.getRect(clock);
          expect(r.top, greaterThanOrEqualTo(0), reason: where);
          expect(r.bottom, lessThanOrEqualTo(tester.view.physicalSize.height / 3 + 0.5), reason: '$where: visible');
          expect(find.textContaining(RegExp(r'\d{1,2}:\d{2}')), findsWidgets, reason: '$where: mm:ss');
          checked++;
          await _close(tester);
        }
      }
    }
    expect(checked, layoutWidths.length * layoutLangs.length * layoutScales.length);
  });

  testWidgets('"Keyinroq" — oyna yopiladi va kontrollerga aytiladi; surib yopish ham', (tester) async {
    final alerts = _Alerts(_state(_item()));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    await tester.tap(find.text('Keyinroq'));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls, ['shown $_id', 'closed $_id']);

    // Qayta keldi — fonni bosib yopildi.
    alerts.put(_state(_item()));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls.last, 'closed $_id');
    await _close(tester);
  });

  testWidgets('karta bosilsa — oyna yopilib, buyurtma sahifasi; "Barchasi" — "Yangi" ro\'yxati', (tester) async {
    final alerts = _Alerts(_state(_item(), others: 2));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    await tester.tap(find.text("Ajrashish bo'yicha maslahat"));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(find.text('page:order:$_id'), findsOneWidget);
    expect(alerts.calls, ['shown $_id', 'closed $_id']);
    await _close(tester);

    final again = _Alerts(_state(_item(), others: 2));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => again)]);
    expect(find.text('Yana 2 ta yangi buyurtma'), findsOneWidget);
    await tester.tap(find.text('Barchasi'));
    await _frames(tester);
    expect(find.text('page:requests:section=new'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('qabul qilingan — natija va "Buyurtmani ochish"; boshqa joyda hal bo\'lgan — "Endi javob kerak emas"', (
    tester,
  ) async {
    final item = _item();
    final alerts = _Alerts(_state(item));
    await _pump(
      tester,
      overrides: [
        newOrderAlertProvider.overrideWith(() => alerts),
        answerProvider.overrideWith(
          () => _Answers(
            AnswerState(
              outcomes: {_id: AnswerOutcome.accepted},
              answeredAt: {_id: DateTime.now().toUtc()},
              deadlines: {_id: item.deadlineAt},
            ),
          ),
        ),
      ],
    );
    expect(find.text('Qabul qilindi'), findsOneWidget);
    expect(find.text('Qabul qilish'), findsNothing);
    expect(find.text('Yopish'), findsOneWidget);
    await tester.tap(find.text('Buyurtmani ochish'));
    await _frames(tester);
    expect(find.text('page:order:$_id'), findsOneWidget);
    await _close(tester);

    final gone = _Alerts(_state(_item(), gone: true));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => gone)]);
    expect(find.text('Endi javob kerak emas'), findsOneWidget);
    expect(find.text('Qabul qilish'), findsNothing);
    await tester.tap(find.text('Yopish'));
    await _frames(tester);
    expect(gone.calls.last, 'closed $_id');
    await _close(tester);
  });

  // 2026-11-21 (MOBILE §8): call-markaz buyurtmani boshqa advokatga o'tkazdi —
  // oyna sababni aytadi, javob tugmalarisiz, ~3 s dan keyin o'zi yopiladi.
  testWidgets('qaytarib olindi — "Buyurtma boshqa mutaxassisga o\'tdi", tugmalarsiz, ~3 s da o\'zi yopiladi', (
    tester,
  ) async {
    final item = _item();
    final alerts = _Alerts(_state(item, gone: true));
    await _pump(
      tester,
      overrides: [
        newOrderAlertProvider.overrideWith(() => alerts),
        answerProvider.overrideWith(() => _Answers(AnswerState(revoked: {_id: DateTime.now().toUtc()}))),
      ],
    );
    expect(find.text("Buyurtma boshqa mutaxassisga o'tdi"), findsOneWidget);
    expect(find.text('Endi bu buyurtmaga javob berish shart emas.'), findsOneWidget);
    expect(find.text('Endi javob kerak emas'), findsNothing, reason: 'umumiy "hal bo\'ldi" emas — aniq sabab');
    expect(find.text('Qabul qilish'), findsNothing);
    expect(find.text('Rad etish'), findsNothing);
    expect(find.text('Yopish'), findsOneWidget);
    // Karta bosilmaydi (buyurtma endi bu advokatniki emas).
    await tester.tap(find.text("Ajrashish bo'yicha maslahat"));
    await _frames(tester, 2);
    expect(find.text('page:order:$_id'), findsNothing);
    await tester.pump(NewOrderSheet.revokedCloseAfter);
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls.last, 'closed $_id');
    await _close(tester);
  });

  testWidgets('rad etish oynasi ochiq turganda buyurtma qaytarib olindi — oyna yopiladi, javob yuborilmaydi', (
    tester,
  ) async {
    final api = FakeWorkApi({'POST /orders/$_id/decline': (_, _) => const <String, dynamic>{}});
    final alerts = _Alerts(_state(_item()));
    await _pump(
      tester,
      overrides: [newOrderAlertProvider.overrideWith(() => alerts), apiClientProvider.overrideWithValue(api)],
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Rad etish'));
    await _frames(tester);
    expect(find.text('Nega rad etasiz?'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(NewOrderSheet)));
    container.read(answerProvider.notifier).revoke(_id);
    await _frames(tester);
    expect(find.text('Nega rad etasiz?'), findsNothing, reason: 'sabablar oynasi yopildi');
    expect(find.text("Buyurtma boshqa mutaxassisga o'tdi"), findsOneWidget);
    expect(api.calls, isEmpty, reason: 'rad etish yuborilmadi');
    await tester.pump(NewOrderSheet.revokedCloseAfter);
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    await _close(tester);
  });

  testWidgets('sabablar oynasi o\'zi yopilayotganda qaytarib olindi — ostidagi oyna yopilib ketmaydi', (tester) async {
    final api = FakeWorkApi({'POST /orders/$_id/decline': (_, _) => const <String, dynamic>{}});
    final alerts = _Alerts(_state(_item()));
    await _pump(
      tester,
      overrides: [newOrderAlertProvider.overrideWith(() => alerts), apiClientProvider.overrideWithValue(api)],
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Rad etish'));
    await _frames(tester);
    expect(find.text('Nega rad etasiz?'), findsOneWidget);
    // Foydalanuvchi oynani yopdi ("Orqaga" yoki sudrab) va shu lahzada qaytarib olish keldi:
    // yopilayotgan oyna qo'riqchisi ostidagi yangi buyurtma oynasini yopmasligi kerak.
    Navigator.of(tester.element(find.text('Nega rad etasiz?'))).pop();
    final container = ProviderScope.containerOf(tester.element(find.byType(NewOrderSheet)));
    container.read(answerProvider.notifier).revoke(_id);
    await _frames(tester);
    expect(find.text('Nega rad etasiz?'), findsNothing);
    expect(find.byType(NewOrderSheet), findsOneWidget, reason: 'yangi buyurtma oynasi o\'z vaqtida yopiladi');
    expect(find.text("Buyurtma boshqa mutaxassisga o'tdi"), findsOneWidget);
    expect(find.text('page:home'), findsOneWidget);
    expect(api.calls, isEmpty, reason: 'rad etish yuborilmadi');
    await tester.pump(NewOrderSheet.revokedCloseAfter);
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(find.text('page:home'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('qaytarib olingan oyna: 320 va 430 pt × 4 til × matn ×1/1,3/2 — butun', (tester) async {
    for (final width in const [320.0, 430.0]) {
      for (final lang in layoutLangs) {
        for (final scale in layoutScales) {
          final where = 'revoked $width/$lang/×$scale';
          final alerts = _Alerts(_state(_item(), gone: true));
          final l = await AppLocalizations.delegate.load(previewLocale(lang));
          await _pump(
            tester,
            overrides: [
              newOrderAlertProvider.overrideWith(() => alerts),
              answerProvider.overrideWith(() => _Answers(AnswerState(revoked: {_id: DateTime.now().toUtc()}))),
            ],
            width: width,
            height: width < 375 ? 640 : 852,
            lang: lang,
            scale: scale,
          );
          expect(find.text(l.newOrderLiveReassigned), findsOneWidget, reason: where);
          expect(find.text(l.newOrderRevokedText), findsOneWidget, reason: where);
          expectWorkWhole(tester, where);
          final close = find.widgetWithText(OutlinedButton, l.commonClose);
          expect(close, findsOneWidget, reason: where);
          _tapSize(tester, close, where);
          await _close(tester);
        }
      }
    }
  });

  testWidgets('eslatma va taklif sarlavhalari', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final soon = NewOrderAlert(
      item: _item(left: const Duration(minutes: 4, seconds: 10)),
      reason: NewOrderReason.reminder,
      at: DateTime.now().toUtc(),
    );
    expect(NewOrderSheet.titleOf(l, soon), 'Javob uchun 5 daqiqa qoldi');
    expect(
      NewOrderSheet.titleOf(
        l,
        NewOrderAlert(item: _item(), reason: NewOrderReason.reminder, at: DateTime.now(), minutesLeft: 10),
      ),
      'Javob uchun 10 daqiqa qoldi',
    );
    expect(
      NewOrderSheet.titleOf(
        l,
        NewOrderAlert(
          item: _item(source: AnswerSource.offer),
          reason: NewOrderReason.arrived,
          at: DateTime.now(),
        ),
      ),
      'Sizga mos yangi buyurtma',
    );
    expect(
      NewOrderSheet.titleOf(l, NewOrderAlert(item: _item(), reason: NewOrderReason.arrived, at: DateTime.now())),
      'Sizga yangi buyurtma keldi',
    );
  });

  testWidgets('o\'sha buyurtma sahifasi ochiq — oyna ochilmaydi (skip)', (tester) async {
    final alerts = _Alerts(_state(_item()));
    await _pump(
      tester,
      overrides: [newOrderAlertProvider.overrideWith(() => alerts)],
      initial: Routes.sellerOrder(_id),
    );
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls, ['skip $_id']);
    await _close(tester);
  });

  testWidgets('ilova fonda — oyna kutadi, qaytganda ochiladi', (tester) async {
    final alerts = _Alerts(NewOrderAlertState.idle);
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    alerts.put(_state(_item()));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    expect(alerts.calls, ['shown $_id']);
    await _close(tester);
  });

  testWidgets('faol qo\'ng\'iroq — tepada banner (oynasiz); bosilsa oyna, "×" — yopiladi', (tester) async {
    final alerts = _Alerts(_state(_item(), view: NewOrderView.banner));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    expect(find.byType(NewOrderBanner), findsOneWidget);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(find.textContaining('Yangi buyurtma', findRichText: true), findsOneWidget);
    expect(alerts.calls, ['shown $_id']);
    expectWorkWhole(tester, 'banner');
    _tapSize(tester, find.byType(IconButton), 'banner ×');

    await tester.tap(find.text("Ajrashish bo'yicha maslahat"));
    await _frames(tester);
    expect(alerts.calls, ['shown $_id', 'expand $_id', 'shown $_id']);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    expect(find.byType(NewOrderBanner), findsNothing);
    await _close(tester);

    final other = _Alerts(_state(_item(), view: NewOrderView.banner));
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => other)]);
    await tester.tap(find.byType(IconButton));
    await _frames(tester);
    expect(other.calls, ['shown $_id', 'closed $_id']);
    expect(find.byType(NewOrderBanner), findsNothing);
    await _close(tester);
  });

  testWidgets('qo\'ng\'iroq sahifasi (ildiz navigatorida) — oyna emas, ovozsiz banner; 8 s da kapsula; '
      'kapsula — oyna; qo\'ng\'iroq yopilsa — oyna o\'zi', (tester) async {
    final alerts = _Alerts(NewOrderAlertState.idle);
    final router = await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    final nav = router.routerDelegate.navigatorKey.currentState!;
    unawaited(
      nav.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: Routes.call),
          builder: (_) => const Scaffold(body: Center(child: Text('call screen'))),
        ),
      ),
    );
    await _frames(tester);
    alerts.put(_state(_item()));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing, reason: 'no sheet (and no sound) over a call');
    expect(find.byType(NewOrderBanner), findsOneWidget);
    expect(alerts.calls, ['call true', 'shown $_id']);

    // 8 s dan keyin — chap yuqorida kichik kapsula (sarlavha va belgi ochiq).
    await tester.pump(NewOrderPill.collapseAfter);
    await _frames(tester);
    expect(find.byType(NewOrderBanner), findsNothing);
    expect(find.byType(NewOrderPill), findsOneWidget);
    final pill = tester.getRect(find.byType(NewOrderPill));
    expect(pill.height, greaterThanOrEqualTo(48));
    expect(pill.left, lessThan(60));
    expect(pill.width, lessThan(140), reason: 'small: icon and mm:ss only');
    expect(find.textContaining(RegExp(r'^\d{1,2}:\d{2}$')), findsOneWidget);

    // Kapsula bosildi — oyna qo'ng'iroq ustida (foydalanuvchi o'zi so'radi).
    await tester.tap(find.byType(NewOrderPill));
    await _frames(tester);
    expect(alerts.calls, ['call true', 'shown $_id', 'expand $_id', 'shown $_id']);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    await tester.tap(find.text('Keyinroq'));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);

    // Yangisi qo'ng'iroq paytida — banner; qo'ng'iroq yopilgach oyna o'zi ochiladi.
    alerts.put(_state(_item()));
    await _frames(tester);
    expect(find.byType(NewOrderBanner), findsOneWidget);
    nav.pop();
    await tester.pump(NewOrderAlertHost.retryEvery);
    await _frames(tester);
    expect(alerts.calls.sublist(alerts.calls.length - 2), ['call false', 'shown $_id']);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    await _close(tester);
  });

  testWidgets('boshqa oyna yoki dialog ochiq — yangi buyurtma oynasi u yopilguncha kutadi', (tester) async {
    final alerts = _Alerts(NewOrderAlertState.idle);
    final router = await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    final nav = router.routerDelegate.navigatorKey.currentState!;
    unawaited(
      showModalBottomSheet<void>(
        context: nav.context,
        builder: (_) => const SizedBox(height: 200, child: Center(child: Text('other sheet'))),
      ),
    );
    await _frames(tester);
    alerts.put(_state(_item()));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(alerts.calls, isEmpty);
    nav.pop();
    await tester.pump(NewOrderAlertHost.retryEvery);
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    expect(alerts.calls, ['shown $_id']);
    await _close(tester);
  });

  testWidgets('banner tor ekranda va katta matnda ham butun', (tester) async {
    for (final lang in layoutLangs) {
      final alerts = _Alerts(_state(_item(), view: NewOrderView.banner));
      await _pump(
        tester,
        overrides: [newOrderAlertProvider.overrideWith(() => alerts)],
        width: 320,
        height: 640,
        lang: lang,
        scale: 2,
      );
      expectWorkWhole(tester, 'banner 320/$lang/×2');
      await _close(tester);
    }
  });

  testWidgets('Tezkor so\'rov xabari — bosilsa sahifa ochiladi', (tester) async {
    final alerts = _Alerts(
      NewOrderAlertState(
        notice: NewWorkNotice(kind: NewWorkKind.urgent, at: DateTime.now().toUtc(), recordId: 'u-7'),
      ),
    );
    await _pump(tester, overrides: [newOrderAlertProvider.overrideWith(() => alerts)]);
    expect(find.text("Sizga Tezkor so'rov biriktirildi"), findsOneWidget);
    await tester.tap(find.text("Sizga Tezkor so'rov biriktirildi"));
    await _frames(tester);
    expect(alerts.calls, ['clearNotice']);
    expect(find.text('page:urgent:u-7'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('haqiqiy kontroller bilan: socket → oyna va bitta signal → "Keyinroq" → qayta chiqmaydi', (tester) async {
    final socket = _Socket();
    final cue = _Cue();
    final api = FakeWorkApi({
      'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'count': 0},
      'GET /orders': (_, _) => {'orders': const <Object>[]},
    });
    await _pump(
      tester,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(socket),
        newOrderHeldProvider.overrideWithValue(false),
        newOrderCueProvider.overrideWithValue(cue),
      ],
    );
    expect(find.byType(NewOrderSheet), findsNothing);
    final due = DateTime.now().toUtc().add(const Duration(minutes: 30));
    Map<String, dynamic> assigned() => {
      'event': 'marketplace.assignment_received',
      'order_id': 'mp-9',
      'work_id': 'MP-20261121-0600',
      'service_title': "Meros bo'yicha maslahat",
      'acceptance_deadline_at': due.toIso8601String(),
    };
    socket.frames.add(assigned());
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsOneWidget);
    expect(find.text("Meros bo'yicha maslahat"), findsOneWidget);
    expect(find.textContaining('MP-20261121-0600', findRichText: true), findsOneWidget);
    expect(cue.played, [NewOrderCueKind.arrived]);

    await tester.tap(find.text('Keyinroq'));
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    socket.frames.add(assigned());
    await _frames(tester);
    expect(find.byType(NewOrderSheet), findsNothing);
    expect(cue.played, hasLength(1));
    await _close(tester);
  });
}
