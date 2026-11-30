import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/app_lock_gate.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_alert_host.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_banner.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_pill.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_sheet.dart';

import '../../helpers/fake_live_activity.dart';
import '../orders/order_test_app.dart' show FakeOrdersApi;

/// Yangi buyurtma qatlami ilovaning o'zida (2026-11-21, INT-1): `app.dart`
/// dagi `MaterialApp.router(builder:)` — ilova qulfi ichida, qo'ng'iroq xosti
/// ichida, sahifalar ustida. Oyna ildiz navigatorida ochiladi; qo'ng'iroq
/// paytidagi banner va kapsula «Qo'ng'iroqqa qaytish» kapsulasini yopmaydi.
/// Tarmoq soxta — production'ga hech narsa ketmaydi.

const _id = 'mo-new';

AnswerItem _item() {
  final due = DateTime.now().toUtc().add(const Duration(minutes: 29));
  return AnswerItem(
    id: _id,
    source: AnswerSource.assignment,
    title: "Ajrashish bo'yicha maslahat",
    question: "Turmush o'rtog'im bilan ajrashmoqchimiz. Bolalar kim bilan qoladi?",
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

NewOrderAlertState _state(NewOrderView view) => NewOrderAlertState(
  current: NewOrderAlert(item: _item(), reason: NewOrderReason.arrived, at: DateTime.now().toUtc(), confirmed: true),
  view: view,
);

/// Holatini test belgilaydigan kontroller; qatlam chaqiruvlari yoziladi.
class _Alerts extends NewOrderAlertController {
  _Alerts(this._initial);

  final NewOrderAlertState _initial;
  final calls = <String>[];

  @override
  NewOrderAlertState build() => _initial;

  @override
  void shown(String id) => calls.add('shown $id');

  @override
  void closed(String id) {
    calls.add('closed $id');
    state = NewOrderAlertState.idle;
  }

  @override
  void skip(String id) => calls.add('skip $id');

  @override
  void setCallScreen(bool on) => calls.add('call $on');
}

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

class _Satisfied extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// Faol yurist (buyurtmaga javob bera oladi).
class _Seller extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-seller', 'role': 'yurist', 'name': 'Dilnoza Rahimova'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: SellerAccess.fromJson(const {
      'limited_access': false,
      'available_actions': {'accept_orders': true, 'secure_chat': true},
    }),
  );
}

/// Suhbat 3:12 dan beri davom etmoqda (LiveKit'ga ulanmaydi).
class _TalkingCall extends CallController {
  _TalkingCall(super.session);

  @override
  CallViewState build() => CallViewState(
    phase: CallPhase.live,
    micOn: true,
    startedAt: DateTime.now().subtract(const Duration(minutes: 3, seconds: 12)),
  );
}

CallSession _call() => const CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-call-1',
  callType: 'audio',
  title: 'Aziz Karimov',
  roomId: 'room-1',
  isCaller: true,
);

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Taymerlar (sanoq, kapsula) testdan keyin qolmasin.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('the real app: the new order sheet opens over the pages, inside the lock and the call host', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'total': 0},
      'GET /secure-chats': (_, _) => const <Object>[],
    });
    final alerts = _Alerts(_state(NewOrderView.sheet));
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          userSocketProvider.overrideWithValue(UserSocket(api)),
          sessionProvider.overrideWith(_Seller.new),
          badgesProvider.overrideWith(_Badges.new),
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          consentGateProvider.overrideWith(_Satisfied.new),
          liveActivityProvider.overrideWithValue(FakeLiveActivityService()),
          launchServiceProvider.overrideWith((ref) {
            final s = LaunchService(live: LiveActivityService(enabled: false), enabled: false);
            ref.onDispose(s.dispose);
            return s;
          }),
          newOrderAlertProvider.overrideWith(() => alerts),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _frames(tester, 12);

    expect(tester.takeException(), isNull);
    final sheet = find.byType(NewOrderSheet);
    expect(sheet, findsOneWidget, reason: 'the sheet is up as soon as the app is ready');
    expect(find.text(l.newOrderArrivedTitle), findsOneWidget);
    expect(alerts.calls, contains('shown $_id'));
    // Sahifa (bosh sahifa) oyna ostida qoladi; oyna — ildiz navigatorida.
    expect(find.byType(CabinetScreen), findsOneWidget);
    expect(ModalRoute.of(tester.element(sheet))!.navigator, same(rootNavigatorKey.currentState));
    expect(ModalRoute.of(tester.element(sheet))!.settings.name, NewOrderAlertHost.routeName);
    // Joyi: ilova qulfi ichida va qo'ng'iroq xosti ichida (uning kapsulasi ustida turadi).
    final host = find.byType(NewOrderAlertHost);
    expect(host, findsOneWidget);
    expect(find.ancestor(of: host, matching: find.byType(CallHost)), findsOneWidget);
    expect(find.ancestor(of: host, matching: find.byType(AppLockGate)), findsOneWidget);
    expect(find.ancestor(of: find.byType(CabinetScreen), matching: find.byType(NewOrderAlertHost)), findsOneWidget);
    await _close(tester);
  });

  testWidgets('during a call (no call screen): the silent banner and the pill start under «Back to call»', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final alerts = _Alerts(_state(NewOrderView.banner));
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(_Seller.new),
          liveActivityProvider.overrideWithValue(FakeLiveActivityService()),
          callControllerProvider.overrideWith2(_TalkingCall.new),
          newOrderAlertProvider.overrideWith(() => alerts),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          // app.dart dagi tartib: qo'ng'iroq xosti → yangi buyurtma qatlami → sahifalar.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 59, bottom: 34),
              viewPadding: const EdgeInsets.only(top: 59, bottom: 34),
            ),
            child: CallHost(
              // Navigator yo'q — ekran ochilmaydi, kapsula qoladi.
              navigatorKey: GlobalKey<NavigatorState>(),
              child: NewOrderAlertHost(navigatorKey: GlobalKey<NavigatorState>(), child: child!),
            ),
          ),
          home: const Scaffold(body: Center(child: Text('page'))),
        ),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(CallHost)), listen: false);
    unawaited(container.read(activeCallProvider.notifier).open(_call()));
    await _frames(tester, 4);

    expect(tester.takeException(), isNull);
    final pill = tester.getRect(find.byType(CallReturnPill));
    expect(pill.top, 59);
    final banner = tester.getRect(find.byType(NewOrderBanner));
    expect(banner.top, greaterThanOrEqualTo(pill.bottom), reason: 'the banner never covers «Back to call»');
    expect(alerts.calls, contains('shown $_id'));

    // 8 s dan keyin banner kapsulaga yig'iladi — u ham «Qo'ng'iroqqa qaytish» ostida.
    await tester.pump(NewOrderPill.collapseAfter);
    await _frames(tester, 4);
    expect(find.byType(NewOrderBanner), findsNothing);
    final small = tester.getRect(find.byType(NewOrderPill));
    expect(small.top, greaterThanOrEqualTo(pill.bottom));
    // Kapsula butun qo'ng'iroq davomida turishi mumkin: sahifa sarlavhasining
    // "orqaga"/yon menyu tugmasi (AppBar, 56) va video qo'ng'iroqdagi
    // "Kichraytirish" (6 + 48) ostida.
    expect(small.top, greaterThanOrEqualTo(pill.bottom + kToolbarHeight));
    expect(small.top - pill.bottom, NewOrderPill.topOffset);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });
}
