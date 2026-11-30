import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary, debugDisableShadows;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_listener.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live_tracker.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/fake_live_activity.dart';
import 'call_fakes.dart';

// Qo'ng'iroq hayoti routerdan ajratilgan (2026-11-21, F1). Avval `CallSession`
// go_router `extra` sida edi: router yangilanganda (ilova 30 s+ fondan qaytdi,
// istalgan 403, advokatga yangi buyurtma) `extra` yo'qolib, qo'ng'iroq ekrani
// kulrang xatoga aylanar, LiveKit jimgina uzilar, backendga "chiqdim/tugatdim"
// ketmas va Live Activity yopilardi.
//
// Bu yerda — ilovaning HAQIQIY routeri (`routerProvider`), haqiqiy sessiya
// (SecureStore'dan tiklanadi, `/auth/me`, rol siyosati, kabinet), haqiqiy
// `CallController` (soxta LiveKit, API, socket — production'ga so'rov yo'q),
// `CallHost` va `callKeeperProvider` (app.dart kabi).

const _me = 'u-client';

Map<String, dynamic> _userJson(String role) => {
  'id': _me,
  'role': role,
  'account_status': 'active',
  'name': 'Aziz Karimov',
  'phone': '+998901234567',
};

CallSession _call({String id = 'call-1'}) => CallSession(
  sessionId: id,
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-$id',
  callType: 'audio',
  title: 'Dilnoza Rahimova',
  roomId: 'room-1',
  isCaller: true,
);

/// Tarmoq o'rnida: sessiya so'rovlari javob beradi, qolgani — 404. Birinchi
/// `/auth/me` — internet yo'q (ilova keshdan ochiladi; keyingi 403 tekshiruvi
/// "yaqinda o'qilgan" deb o'tkazib yuborilmasin).
class _Api extends ApiClient {
  _Api(SecureStore store, {required this.role}) : super(tokens: store);

  final String role;
  final requests = <String>[];
  final _events = StreamController<ApiEvent>.broadcast();
  bool _meOffline = true;

  /// `GET /me/navigation` dagi yopiq sahifalar.
  List<String> hidden = const [];

  void emit(ApiEvent e) => _events.add(e);

  int count(String request) => requests.where((r) => r == request).length;

  @override
  Stream<ApiEvent> get events => _events.stream;

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    requests.add('$method $path');
    if (method == 'GET' && path == '/auth/me') {
      if (_meOffline) {
        _meOffline = false;
        throw ApiError.network();
      }
      return _userJson(role);
    }
    if (method == 'GET' && path == '/me/navigation') return {'hidden_page_ids': hidden};
    if (method == 'GET' && path == '/lawyers/me/cabinet') {
      return {
        'limited_access': false,
        'available_actions': {'accept_orders': true, 'secure_chat': true, 'calls': true},
        'new_orders': <Object>[],
      };
    }
    throw ApiError(404, message: 'Not Found');
  }

  @override
  Future<void> revokeSession({String? access, String? refresh}) async => requests.add('POST /auth/logout');
}

/// Tokenlar ombori: o'chirilgan payt umumiy tartib jurnaliga yoziladi.
class _Store extends SecureStore {
  _Store(this.order);

  final List<String> order;

  @override
  Future<void> clear() async {
    order.add('tokens cleared');
    await super.clear();
  }
}

/// Qo'ng'iroq API'si: tugatish/chiqish umumiy tartib jurnaliga ham yoziladi.
class _Repo extends FakeCallsRepository {
  _Repo(this.order) : super(onCall: (_, _) async => fakeCallInfo(people: const {_me: 'joined', 'u-adv': 'joined'}));

  final List<String> order;

  @override
  Future<void> hangUp(CallSession s) async {
    order.add('call end');
    await super.hangUp(s);
  }

  @override
  Future<void> leave(CallSession s) async {
    order.add('call leave');
    await super.leave(s);
  }
}

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Roziliklar qabul qilingan; [require] — yangi hujjat chiqdi (router stekni almashtiradi).
class _Consent extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;

  void require() => state = ConsentGateStatus.required;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// app.dart dagi qo'ng'iroq qismi: qo'ng'iroq va javob muddati ilova bo'yi
/// tirik, kiruvchi qo'ng'iroq kuzatuvchisi va qo'ng'iroq xosti router ustida.
class _TestApp extends ConsumerWidget {
  const _TestApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(callKeeperProvider, (_, _) {});
    ref.listen(sellerDeadlineLiveActivityProvider, (_, _) {});
    return MaterialApp.router(
      theme: AppTheme.light(),
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      scaffoldMessengerKey: rootMessengerKey,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => IncomingCallListener(child: CallHost(child: child ?? const SizedBox.shrink())),
    );
  }
}

class _App {
  _App({
    required this.tester,
    required this.container,
    required this.api,
    required this.repo,
    required this.media,
    required this.socket,
    required this.live,
    required this.order,
  });

  final WidgetTester tester;
  final ProviderContainer container;
  final _Api api;
  final _Repo repo;
  final FakeCallMedia media;
  final FakeUserSocket socket;
  final FakeLiveActivityService live;

  /// Umumiy tartib: qo'ng'iroqni tugatish va tokenlarni o'chirish.
  final List<String> order;

  GoRouter get router => container.read(routerProvider);

  /// Eng ustidagi GoRouter sahifasi (qo'ng'iroq sahifasi bunga kirmaydi).
  String get location => router.state.uri.path;
  ActiveCall? get active => container.read(activeCallProvider);

  /// Router yangilanishlari (go_router `refresh()` — `routeInformationProvider` xabari).
  int refreshes = 0;

  void countRefreshes() {
    refreshes = 0;
    router.routeInformationProvider.addListener(() => refreshes++);
  }

  /// Kadrlar, LiveKit soxtasining haqiqiy navbati va sahifa animatsiyalari.
  Future<void> settle({Duration frames = const Duration(milliseconds: 600)}) async {
    await tester.pump();
    await settleCall(tester);
    await tester.pump(frames);
    await settleCall(tester);
  }

  /// Qo'ng'iroq ochiladi (`openCall` kabi) va advokat qo'shiladi (suhbat).
  Future<(CallSession, CallController, Future<void>)> startCall() async {
    final session = _call();
    final done = container.read(activeCallProvider.notifier).open(session);
    await settle();
    media.room.join('u-adv', name: 'Dilnoza Rahimova');
    await settle();
    final ctrl = container.read(callControllerProvider(session).notifier);
    expect(container.read(callControllerProvider(session)).phase, CallPhase.live);
    return (session, ctrl, done);
  }

  /// Qo'ng'iroq o'sha-o'sha: boshqaruvchi qayta yaratilmagan, LiveKit uzilmagan,
  /// backendga chiqish/tugatish ketmagan, Live Activity ochiq.
  void expectCallIntact(CallSession session, CallController ctrl, {bool screen = true}) {
    expect(tester.takeException(), isNull);
    expect(identical(container.read(callControllerProvider(session).notifier), ctrl), isTrue);
    expect(media.rooms, hasLength(1), reason: 'no reconnect');
    expect(media.room.disposed, isFalse);
    expect(media.room.connected, isTrue);
    expect(repo.hungUp, isEmpty);
    expect(repo.left, isEmpty);
    expect(repo.sockets.single.sent, isNot(anyOf(contains('call.leave'), contains('call.end'))));
    expect(order, isNot(contains('call end')));
    expect(live.open, contains('call:${session.sessionId}'));
    expect(active?.session, same(session));
    expect(find.byType(CallScreen), screen ? findsOneWidget : findsNothing);
  }

  /// Daraxt yopiladi (taymerlar va LiveKit soxtasi tozalanadi).
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await settleCall(tester);
  }
}

Future<_App> _boot(WidgetTester tester, {String role = 'client'}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  FlutterSecureStorage.setMockInitialValues({
    'access_token': 'acc',
    'refresh_token': 'ref',
    'session_user': jsonEncode(_userJson(role)),
  });
  final order = <String>[];
  final store = _Store(order);
  final api = _Api(store, role: role);
  final repo = _Repo(order);
  final media = FakeCallMedia();
  final socket = FakeUserSocket();
  final live = FakeLiveActivityService();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(CallDevice(enabled: false)),
        liveActivityProvider.overrideWithValue(live),
        badgesProvider.overrideWith(_Badges.new),
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        consentGateProvider.overrideWith(_Consent.new),
      ],
      child: const _TestApp(),
    ),
  );
  final app = _App(
    tester: tester,
    container: ProviderScope.containerOf(tester.element(find.byType(CallHost)), listen: false),
    api: api,
    repo: repo,
    media: media,
    socket: socket,
    live: live,
    order: order,
  );
  await app.settle(frames: const Duration(seconds: 1));
  expect(app.container.read(sessionProvider).isSignedIn, isTrue);
  return app;
}

/// Ochiq qo'ng'iroq ekrani — ildiz navigatoridagi oddiy sahifa (GoRouter yo'li emas).
void _expectPlainRootPage(_App app) {
  final route = ModalRoute.of(app.tester.element(find.byType(CallScreen)))!;
  expect(route.settings.name, Routes.call);
  expect(route.settings, isNot(isA<Page<Object?>>()));
  expect(route.navigator, same(rootNavigatorKey.currentState));
}

/// Kapsula ostidagi sahifa uchun: suhbat 3:12 dan beri davom etmoqda.
class _TalkingCall extends CallController {
  _TalkingCall(super.session);

  @override
  CallViewState build() => CallViewState(
    phase: CallPhase.live,
    micOn: true,
    startedAt: DateTime.now().subtract(const Duration(minutes: 3, seconds: 12)),
  );
}

/// `--dart-define=CALL_HOST_SHOTS=true` — kapsula rasmlari
/// `build/previews/call_host/` ga (qo'lda ko'rish uchun).
const _shots = bool.fromEnvironment('CALL_HOST_SHOTS');

/// Ekransiz qo'ng'iroq: oddiy sahifa (sarlavha va ro'yxat) ustida kapsula —
/// navigator yo'q, shuning uchun ekran ochilmaydi va kapsula qoladi.
Future<void> _pumpPill(
  WidgetTester tester, {
  required double width,
  required String lang,
  required double scale,
}) async {
  tester.view.physicalSize = Size(width * 3, 700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  if (_shots) {
    // Rasmda soya haqiqiydek (flutter_test standart — xiralashtirmaydi).
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
  }
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(SignedInClient.new),
        liveActivityProvider.overrideWithValue(FakeLiveActivityService()),
        callControllerProvider.overrideWith2(_TalkingCall.new),
      ],
      child: RepaintBoundary(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              padding: const EdgeInsets.only(top: 59, bottom: 34),
              viewPadding: const EdgeInsets.only(top: 59, bottom: 34),
            ),
            child: CallHost(navigatorKey: GlobalKey<NavigatorState>(), child: child!),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              appBar: AppBar(title: Text(AppLocalizations.of(context).callsTitle)),
              body: ListView(children: [for (var i = 0; i < 8; i++) ListTile(title: Text('Dilnoza Rahimova $i'))]),
            ),
          ),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(CallHost)), listen: false);
  unawaited(container.read(activeCallProvider.notifier).open(_call()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('capsule layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    for (final width in const [320.0, 393.0, 430.0]) {
      for (final lang in const ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('"Back to call · 03:12" fits, is a ≥ 48 pt target and pushes the page down '
              '(${width.toInt()} pt, $lang, text ×$scale)', (tester) async {
            await _pumpPill(tester, width: width, lang: lang, scale: scale);
            expect(tester.takeException(), isNull, reason: 'no overflow');
            final pill = find.byType(CallReturnPill);
            expect(pill, findsOneWidget);
            final l = lookupAppLocalizations(previewLocale(lang));
            expect(find.text(l.callsBackToCallTime('03:12')), findsOneWidget);
            final band = tester.getRect(pill);
            expect(band.top, 59, reason: 'right under the status bar');
            // Bosiladigan joy — kapsula va uning tepa/past bo'shlig'i (≥ 48 pt);
            // tasma chetlari ostidagi sahifaga o'tadi.
            final target = tester.getRect(find.descendant(of: pill, matching: find.byType(GestureDetector)));
            expect(target.height, greaterThanOrEqualTo(48));
            expect(target.width, lessThan(width));
            final capsule = tester.getRect(find.descendant(of: pill, matching: find.byType(Container)).first);
            expect(capsule.left, greaterThanOrEqualTo(16));
            expect(capsule.right, lessThanOrEqualTo(width - 16));
            expect(capsule.height, greaterThanOrEqualTo(44));
            // Sahifa (sarlavha qatori) kapsula ostidan boshlanadi; sarlavha foni tepagacha.
            expect(tester.getRect(find.byType(NavigationToolbar)).top, greaterThanOrEqualTo(band.bottom - 0.5));
            expect(tester.getRect(find.byType(AppBar)).top, 0);
            if (_shots && scale != 1.3) {
              final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
              await tester.runAsync(() async {
                final image = await boundary.toImage(pixelRatio: 3);
                final data = await image.toByteData(format: ui.ImageByteFormat.png);
                final file = File('build/previews/call_host/pill_${width.toInt()}_${lang}_x$scale.png');
                await file.parent.create(recursive: true);
                await file.writeAsBytes(data!.buffer.asUint8List());
              });
            }
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });

  group('activeCallProvider', () {
    test('open writes the call at once; the future completes when the call is finished', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final session = _call();
      var done = false;
      unawaited(c.read(activeCallProvider.notifier).open(session).then((_) => done = true));
      final active = c.read(activeCallProvider)!;
      expect(active.session, same(session));
      expect(active.screen, isTrue);
      expect(active.instant, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      c.read(activeCallProvider.notifier).finish(_call());
      expect(c.read(activeCallProvider), isNotNull, reason: 'another session object — not this call');
      c.read(activeCallProvider.notifier).finish(session);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(activeCallProvider), isNull);
      expect(done, isTrue);
    });

    test('the same call only shows its screen again; another call hangs the first one up first', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final calls = c.read(activeCallProvider.notifier);
      final first = _call();
      final firstDone = calls.open(first, instant: true);
      final id = c.read(activeCallProvider)!.id;
      expect(c.read(activeCallProvider)!.instant, isTrue);

      // O'sha qo'ng'iroq (bir xil call_id, yangi join-token) — yangi qo'ng'iroq emas.
      final again = calls.open(_call());
      expect(c.read(activeCallProvider)!.id, id);
      expect(c.read(activeCallProvider)!.session, same(first));
      expect(c.read(activeCallProvider)!.showSeq, 1);

      final log = <String>[];
      calls.bind(id, () async => log.add('hang up first'));
      final second = _call(id: 'call-2');
      final secondDone = calls.open(second);
      await firstDone;
      await again;
      expect(log, ['hang up first']);
      expect(c.read(activeCallProvider)!.session, same(second));
      expect(c.read(activeCallProvider)!.id, greaterThan(id));

      await calls.hangUp();
      await secondDone;
      expect(c.read(activeCallProvider), isNull);
    });

    test('hangUp waits for the farewell at most the limit; without a binding it only closes the record', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final calls = c.read(activeCallProvider.notifier);
      unawaited(calls.open(_call()));
      final never = Completer<void>();
      calls.bind(c.read(activeCallProvider)!.id, () => never.future);
      final watch = Stopwatch()..start();
      await calls.hangUp(limit: const Duration(milliseconds: 50));
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(c.read(activeCallProvider), isNull);

      unawaited(calls.open(_call(id: 'call-2')));
      await calls.hangUp();
      expect(c.read(activeCallProvider), isNull);
      // Faol qo'ng'iroq yo'q — darhol.
      await calls.hangUp();
    });
  });

  testWidgets('the real router: a call survives router.refresh, a 403 (ForbiddenEvent → /auth/me), refreshAll and '
      'an unchanged role policy — none of these even refresh the router; a changed policy does, the call stays', (
    tester,
  ) async {
    final app = await _boot(tester);
    expect(app.location, Routes.clientHome);
    // `/call` — GoRouter yo'li emas (faqat sahifa nomi); kiruvchi qo'ng'iroq — yo'l.
    final paths = <String>[];
    void walk(List<RouteBase> routes) {
      for (final r in routes) {
        if (r is GoRoute) paths.add(r.path);
        walk(r.routes);
      }
    }

    walk(app.router.configuration.routes);
    expect(paths, contains(Routes.incomingCall));
    expect(paths, isNot(contains(Routes.call)));

    final (session, ctrl, done) = await app.startCall();
    var ended = false;
    unawaited(done.then((_) => ended = true));
    _expectPlainRootPage(app);
    expect(app.location, Routes.clientHome, reason: 'the address bar does not change');
    expect(app.live.log, contains('show call:call-1'));
    app.countRefreshes();

    // Ilova fondan qaytdi va h.k. — router o'zi yangilanadi.
    app.router.refresh();
    await app.settle();
    expect(app.refreshes, 1);
    app.expectCallIntact(session, ctrl);

    // Istalgan 403: sessiya `/auth/me` ni qayta o'qiydi — o'sha foydalanuvchi.
    final meBefore = app.api.count('GET /auth/me');
    app.api.emit(const ForbiddenEvent('forbidden'));
    await app.settle();
    expect(app.api.count('GET /auth/me'), meBefore + 1, reason: 'the 403 was handled');
    expect(app.refreshes, 1, reason: 'the same user does not refresh the router');
    app.expectCallIntact(session, ctrl);

    // Ilova 30 s+ fondan qaytdi: hammasi qayta o'qiladi (o'sha qiymatlar).
    unawaited(app.container.read(sessionProvider.notifier).refreshAll());
    await app.settle();
    unawaited(app.container.read(sessionProvider.notifier).reloadPolicy());
    await app.settle();
    expect(app.refreshes, 1);
    app.expectCallIntact(session, ctrl);

    // Rol siyosati o'zgardi (joriy sahifa ochiq) — router yangilanadi, qo'ng'iroq joyida.
    app.api.hidden = const ['academy'];
    unawaited(app.container.read(sessionProvider.notifier).reloadPolicy());
    await app.settle();
    expect(app.refreshes, 2);
    expect(app.location, Routes.clientHome);
    app.expectCallIntact(session, ctrl);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(ended, isFalse);

    // Tugatish: chaqiruvchi ikki kishilik qo'ng'iroqni hamma uchun tugatadi —
    // BIR marta; ekran yopiladi, openCall kelajagi tugaydi, orol yopiladi.
    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    await tester.tap(find.byTooltip(l.callsEnd));
    await app.settle();
    expect(find.byType(CallScreen), findsNothing);
    expect(app.active, isNull);
    expect(ended, isTrue);
    expect(app.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
    expect(app.repo.sockets.single.sent.where((e) => e == 'call.end'), hasLength(1));
    expect(app.live.open, isEmpty);
    expect(app.location, Routes.clientHome);
    await app.close();
  });

  testWidgets('advokat: a new order (marketplace.assignment_received → the cabinet is re-read) keeps the call; '
      'the router is not refreshed', (tester) async {
    final app = await _boot(tester, role: 'advokat');
    expect(app.location, Routes.cabinet);
    final cabinetBefore = app.api.count('GET /lawyers/me/cabinet');
    expect(cabinetBefore, greaterThan(0));
    final (session, ctrl, _) = await app.startCall();
    app.countRefreshes();

    app.socket.emit({'event': 'marketplace.assignment_received', 'order_id': 'ord-1'});
    await app.settle(); // 400 ms dan keyin kabinet qayta o'qiladi
    expect(app.api.count('GET /lawyers/me/cabinet'), cabinetBefore + 1, reason: 'the new-order path ran');
    expect(app.refreshes, 0);
    app.expectCallIntact(session, ctrl);

    unawaited(app.container.read(sessionProvider.notifier).reloadSellerAccess());
    await app.settle();
    expect(app.refreshes, 0);
    app.expectCallIntact(session, ctrl);
    _expectPlainRootPage(app);
    await app.close();
  });

  testWidgets('the stack changes under the call (a `go` elsewhere): the call goes on behind "Back to call"; tapping '
      'it brings the screen back; hanging up there completes openCall', (tester) async {
    final app = await _boot(tester);
    final (session, ctrl, done) = await app.startCall();
    var ended = false;
    unawaited(done.then((_) => ended = true));

    // Masalan, vidjet yoki Live Activity bosildi (`go`) — butun stek almashadi,
    // qo'ng'iroq sahifasi ostidagi sahifa bilan birga yopiladi.
    app.router.go(Routes.notifications);
    await app.settle();
    expect(app.location, Routes.notifications);
    app.expectCallIntact(session, ctrl, screen: false);
    expect(app.active!.screen, isFalse);
    final pill = find.byType(CallReturnPill);
    expect(pill, findsOneWidget);
    expect(find.textContaining("Qo'ng'iroqqa qaytish · 00:"), findsOneWidget);
    // Kapsula status bar ostida, sahifa undan pastda boshlanadi.
    final padding = MediaQuery.paddingOf(tester.element(find.byType(Scaffold).last));
    expect(padding.top, greaterThanOrEqualTo(tester.getRect(pill).bottom - 1));
    expect(tester.getSize(pill).height, greaterThanOrEqualTo(48));

    await tester.tap(pill);
    await app.settle();
    app.expectCallIntact(session, ctrl);
    _expectPlainRootPage(app);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(app.location, Routes.notifications);
    expect(ended, isFalse);

    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    await tester.tap(find.byTooltip(l.callsEnd));
    await app.settle();
    expect(find.byType(CallScreen), findsNothing);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(ended, isTrue);
    expect(app.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
    expect(app.live.open, isEmpty);
    expect(app.location, Routes.notifications, reason: 'the page under the call stays');
    await app.close();
  });

  testWidgets('a page pushed over the call screen shows the capsule (a dialog does not); the capsule brings the '
      'screen to the top; a new consent waits until the call ends', (tester) async {
    final app = await _boot(tester);
    final (session, ctrl, _) = await app.startCall();

    // Dialog — ekranni yopmaydi.
    final callContext = tester.element(find.byType(CallScreen));
    unawaited(
      showDialog<void>(
        context: callContext,
        builder: (_) => const AlertDialog(content: Text('dialog')),
      ),
    );
    await app.settle();
    expect(find.text('dialog'), findsOneWidget);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(app.active!.screen, isTrue);
    Navigator.of(callContext).pop();
    await app.settle();

    // Ustiga sahifa chiqdi (masalan, to'lov xabaridagi "Ochish") — kapsula.
    unawaited(app.router.push(Routes.notifications));
    await app.settle();
    expect(find.byType(CallReturnPill), findsOneWidget);
    expect(app.active!.screen, isFalse);
    app.expectCallIntact(session, ctrl, screen: false);
    // Sahifa yopildi — qo'ng'iroq ekrani yana ko'rinadi, kapsula yo'q.
    app.router.pop();
    await app.settle();
    expect(find.byType(CallReturnPill), findsNothing);
    app.expectCallIntact(session, ctrl);

    // Yana ustiga sahifa; kapsula bosilsa — ekran eng tepaga (sahifa ostida qoladi).
    unawaited(app.router.push(Routes.notifications));
    await app.settle();
    await tester.tap(find.byType(CallReturnPill));
    await app.settle();
    app.expectCallIntact(session, ctrl);
    expect(ModalRoute.of(tester.element(find.byType(CallScreen)))!.isCurrent, isTrue);
    expect(app.location, Routes.notifications);

    // Yangi hujjatga rozilik kerak bo'ldi — qo'ng'iroq ekrani ochiq ekan, kutadi
    // (avval `/call` yo'li ozod edi); qo'ng'iroq tugagach — rozilik sahifasi.
    (app.container.read(consentGateProvider.notifier) as _Consent).require();
    await app.settle();
    app.expectCallIntact(session, ctrl);
    expect(app.location, Routes.notifications);
    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    await tester.tap(find.byTooltip(l.callsEnd));
    await app.settle();
    expect(find.byType(CallScreen), findsNothing);
    expect(app.location, Routes.consents);
    await app.close();
  });

  testWidgets('signing out mid-call: the call is ended (signal and POST) before the tokens are cleared', (
    tester,
  ) async {
    final app = await _boot(tester);
    final (_, _, done) = await app.startCall();
    var ended = false;
    unawaited(done.then((_) => ended = true));

    final out = app.container.read(sessionProvider.notifier).signOut();
    await app.settle(frames: const Duration(seconds: 3));
    await out;
    expect(app.order, containsAllInOrder(['call end', 'tokens cleared']));
    expect(app.repo.sockets.single.sent, contains('call.end'));
    expect(app.repo.hungUp, hasLength(1), reason: 'once');
    expect(app.container.read(sessionProvider).status, AuthStatus.signedOut);
    expect(app.active, isNull);
    expect(ended, isTrue);
    await app.settle();
    expect(find.byType(CallScreen), findsNothing);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(app.live.open, isEmpty);
    await app.close();
  });

  test('no CallSession travels through go_router extra; app.dart hosts the call', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      if (RegExp(r'Routes\.call\s*,\s*extra').hasMatch(src) ||
          RegExp(r'extra:\s*session\b').hasMatch(src) ||
          src.contains('as CallSession') ||
          src.contains('is CallSession')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);

    final app = File('lib/app.dart').readAsStringSync();
    expect(app, contains('CallHost('));
    expect(app, contains('ref.listen(callKeeperProvider'));
  });
}
