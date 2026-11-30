import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_service.dart';
import 'package:tezkor_himoya_app/core/launch/quick_actions_port.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';

import '../orders/order_test_app.dart' show FakeOrdersApi;

/// `app.dart` dagi yagona darvoza (ilova qulfi → sessiya va kirish
/// animatsiyasi → rozilik → rol): haqiqiy ilova ildizi, native kanal o'rnida
/// sinov kanali, tarmoq soxta (production'ga hech narsa ketmaydi).

/// Kirish animatsiyasi: sinov o'zi tugatadi ([finish]); splash'dagi logo
/// animatsiyasining `done()` chaqiruvi hisobga olinmaydi.
class _Intro extends IntroDoneController {
  _Intro(this.initial);

  final bool initial;

  @override
  bool build() => initial;

  @override
  void done() {}

  void finish() => state = true;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void put(SessionState s) => state = s;
}

class _Consent extends ConsentGateController {
  _Consent(this.initial);

  final ConsentGateStatus initial;

  @override
  ConsentGateStatus build() => initial;

  void put(ConsentGateStatus s) => state = s;
}

class _Quick implements QuickActionsPort {
  final sets = <List<QuickLaunchItem>>[];
  int clears = 0;

  @override
  Future<void> initialize(void Function(String type) onAction) async {}

  @override
  Future<void> setItems(List<QuickLaunchItem> items) async => sets.add(items);

  @override
  Future<void> clear() async => clears++;
}

SessionState _signedIn(String role, {PolicyStatus policy = PolicyStatus.ready}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'me', 'role': role, 'name': 'Sinov Foydalanuvchi'}),
  policy: RolePolicyState(policy, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
  seller: role == 'client'
      ? null
      : SellerAccess.fromJson({
          'limited_access': false,
          'available_actions': {'accept_orders': true, 'secure_chat': true},
        }),
);

const _signedOut = SessionState(status: AuthStatus.signedOut);

void main() {
  const channel = MethodChannel('tezkor/launch_gate_test');
  late List<Map<String, Object?>> takes;
  late _Quick quick;
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  setUp(() {
    takes = [];
    quick = _Quick();
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    required SessionState session,
    ConsentGateStatus consent = ConsentGateStatus.satisfied,
    bool introDone = true,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // "Harakatni kamaytirish": sahifalar tinchiydi (pumpAndSettle tugaydi).
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'take' || takes.isEmpty) return null;
      return takes.removeAt(0);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'total': 0},
      'GET /secure-chats': (_, _) => const <Object>[],
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          userSocketProvider.overrideWithValue(UserSocket(api)),
          sessionProvider.overrideWith(() => _Session(session)),
          badgesProvider.overrideWith(_Badges.new),
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(() => _Intro(introDone)),
          consentGateProvider.overrideWith(() => _Consent(consent)),
          launchServiceProvider.overrideWith((ref) {
            final s = LaunchService(
              live: LiveActivityService(enabled: false),
              channel: channel,
              quickActions: quick,
              enabled: true,
            );
            ref.onDispose(s.dispose);
            return s;
          }),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
  }

  /// Native tomon: vidjet / Siri / Assistant ilovani ochdi.
  Future<void> nativeOpen(WidgetTester tester, Map<String, Object?> payload) async {
    takes.add(payload);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('opened')),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  String here(ProviderContainer c) => c.read(routerProvider).state.uri.toString();

  testWidgets('signed in: a widget opens SOS above Home; the quick menu lists the client items', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    expect(here(c), Routes.clientHome);
    expect(quick.sets.last.map((i) => i.key), [LaunchKey.ai, LaunchKey.sos, LaunchKey.orders, LaunchKey.chats]);

    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});
    expect(tester.takeException(), isNull);
    expect(find.byType(SosScreen), findsOneWidget);
    expect(here(c), Routes.sos);
    expect(c.read(routerProvider).canPop(), isTrue);
  });

  testWidgets('app lock: the page waits while held and opens once released', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    c.read(launchHoldProvider.notifier).hold(#appLock);
    await nativeOpen(tester, {'to': 'orders', 'source': 'shortcut'});
    expect(here(c), Routes.clientHome);

    c.read(launchHoldProvider.notifier).release(#appLock);
    await tester.pumpAndSettle();
    expect(here(c), Routes.orders);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed out: Welcome first; after sign-in the page opens, a Siri question is not sent', (tester) async {
    final c = await pumpApp(tester, session: _signedOut);
    expect(here(c), Routes.welcome);
    expect(quick.clears, 1, reason: 'no quick actions while signed out');

    await nativeOpen(tester, {'to': 'ai', 'source': 'intent', 'q': 'Maxfiy savol'});
    expect(here(c), Routes.welcome);

    (c.read(sessionProvider.notifier) as _Session).put(_signedIn('client'));
    await tester.pumpAndSettle();
    expect(here(c), Routes.ai);
    expect(find.byType(AiChatScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an old native register payload (to: register): a signed-in account lands home', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    await nativeOpen(tester, {'to': 'register', 'ref': 'THREF001', 'source': 'link'});
    expect(here(c), Routes.clientHome);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an old native register payload while signed out never opens a page after sign-in', (tester) async {
    final c = await pumpApp(tester, session: _signedOut);
    await nativeOpen(tester, {'to': 'register', 'ref': 'THREF001', 'source': 'link'});
    expect(here(c), anyOf(Routes.welcome, startsWith(Routes.register)));
    (c.read(sessionProvider.notifier) as _Session).put(_signedIn('client'));
    await tester.pumpAndSettle();
    expect(here(c), Routes.clientHome, reason: 'dropped, not replayed into the signed-in account');
    expect(tester.takeException(), isNull);
  });

  testWidgets('signing out drops the page that was waiting', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    final session = c.read(sessionProvider.notifier) as _Session;
    c.read(launchHoldProvider.notifier).hold(#appLock);
    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});

    session.put(_signedOut);
    await tester.pumpAndSettle();
    c.read(launchHoldProvider.notifier).release(#appLock);
    session.put(_signedIn('client'));
    await tester.pumpAndSettle();
    expect(here(c), Routes.clientHome);
    expect(find.byType(SosScreen), findsNothing);
  });

  testWidgets('consents required: SOS opens at once, "My orders" waits for the consents', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'), consent: ConsentGateStatus.required);
    expect(here(c), Routes.consents);

    await nativeOpen(tester, {'to': 'orders', 'source': 'widget'});
    expect(here(c), Routes.consents);

    (c.read(consentGateProvider.notifier) as _Consent).put(ConsentGateStatus.satisfied);
    await tester.pumpAndSettle();
    expect(here(c), Routes.orders);

    (c.read(consentGateProvider.notifier) as _Consent).put(ConsentGateStatus.required);
    await tester.pumpAndSettle();
    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});
    expect(here(c), Routes.sos);
    expect(tester.takeException(), isNull);
  });

  testWidgets('advocate: the SOS widget opens the cabinet and says the page is closed', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('advokat'));
    expect(quick.sets.last.map((i) => i.key), [
      LaunchKey.orders,
      LaunchKey.services,
      LaunchKey.chats,
      LaunchKey.profile,
    ]);
    // Soxta tarmoqning 404 xabarlari (kabinet ma'lumotlari) navbatni band qilmasin.
    rootMessengerKey.currentState!.clearSnackBars();
    await tester.pumpAndSettle();
    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});
    expect(here(c), Routes.cabinet);
    expect(find.text(l.commonPageClosed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cold start: the tap that launched the app waits for the intro and the session, then opens once', (
    tester,
  ) async {
    // Ilova shu bosish bilan ishga tushdi: so'rov `takeInitial` (kanal `take`) orqali.
    takes.add({'to': 'sos', 'source': 'widget'});
    final c = await pumpApp(tester, session: const SessionState(), introDone: false);
    // Splash'dagi logo animatsiyasining taymerlari (≤ 300 ms + 400 ms).
    await tester.pump(const Duration(seconds: 1));
    expect(here(c), Routes.splash);
    expect(takes, isEmpty, reason: 'taken at startup');

    (c.read(sessionProvider.notifier) as _Session).put(_signedIn('client'));
    await tester.pumpAndSettle();
    expect(here(c), Routes.splash, reason: 'the intro is still playing');
    expect(find.byType(SosScreen), findsNothing);

    (c.read(introDoneProvider.notifier) as _Intro).finish();
    await tester.pumpAndSettle();
    expect(find.byType(SosScreen), findsOneWidget);
    expect(here(c), Routes.sos);
    final router = c.read(routerProvider);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(here(c), Routes.clientHome);
    expect(find.byType(SosScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the quick menu follows sign-out, sign-in, the role and the app language', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    final session = c.read(sessionProvider.notifier) as _Session;
    expect(quick.sets.last.map((i) => i.key), [LaunchKey.ai, LaunchKey.sos, LaunchKey.orders, LaunchKey.chats]);
    final clears = quick.clears;

    session.put(_signedOut);
    await tester.pumpAndSettle();
    expect(quick.clears, clears + 1);

    session.put(_signedIn('yurist'));
    await tester.pumpAndSettle();
    rootMessengerKey.currentState!.clearSnackBars();
    await tester.pumpAndSettle();
    expect(quick.sets.last.map((i) => i.key), [
      LaunchKey.orders,
      LaunchKey.services,
      LaunchKey.chats,
      LaunchKey.profile,
    ]);
    expect(quick.sets.last.first.title, l.launchQuickRequests);

    await c.read(localeProvider.notifier).set('ru');
    await tester.pumpAndSettle();
    expect(quick.sets.last.first.title, 'Заказы');
    expect(tester.takeException(), isNull);
  });

  testWidgets('consents still being checked: SOS opens at once, "My orders" waits for the result', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'), consent: ConsentGateStatus.checking);
    final gate = c.read(consentGateProvider.notifier) as _Consent;
    expect(here(c), Routes.clientHome);

    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});
    expect(here(c), Routes.sos);
    c.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(here(c), Routes.clientHome);

    await nativeOpen(tester, {'to': 'orders', 'source': 'shortcut'});
    expect(here(c), Routes.clientHome, reason: 'would be replaced by /consents and lost');

    gate.put(ConsentGateStatus.required);
    await tester.pumpAndSettle();
    expect(here(c), Routes.consents);

    gate.put(ConsentGateStatus.satisfied);
    await tester.pumpAndSettle();
    expect(here(c), Routes.orders);
    expect(tester.takeException(), isNull);
  });

  testWidgets('role policy still loading: "My cases" waits without a false "closed" notice, then opens', (
    tester,
  ) async {
    final c = await pumpApp(tester, session: _signedIn('yurist', policy: PolicyStatus.loading));
    expect(here(c), Routes.cabinet);
    expect(quick.sets, isEmpty, reason: 'the quick menu is left alone until the policy is known');
    // Soxta tarmoqning 404 xabarlari (kabinet ma'lumotlari) navbatni band qilmasin.
    rootMessengerKey.currentState!.clearSnackBars();
    await tester.pumpAndSettle();

    await nativeOpen(tester, {'to': 'cases', 'source': 'shortcut'});
    expect(here(c), Routes.cabinet);
    expect(find.text(l.commonPageClosed), findsNothing);

    (c.read(sessionProvider.notifier) as _Session).put(_signedIn('yurist'));
    await tester.pumpAndSettle();
    expect(here(c), Routes.cases);
    expect(find.text(l.commonPageClosed), findsNothing);
    expect(quick.sets.last.map((i) => i.key), [
      LaunchKey.orders,
      LaunchKey.services,
      LaunchKey.chats,
      LaunchKey.profile,
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap on the widget background brings the app forward without closing the open page', (tester) async {
    final c = await pumpApp(tester, session: _signedIn('client'));
    await nativeOpen(tester, {'to': 'sos', 'source': 'widget'});
    expect(here(c), Routes.sos);

    await nativeOpen(tester, {'to': 'home', 'source': 'widget'});
    expect(here(c), Routes.sos);
    expect(find.byType(SosScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
