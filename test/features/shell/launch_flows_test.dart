import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/launch/launch_target.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';

import '../orders/order_test_app.dart' show FakeOrdersApi;

/// Tashqaridan ochish (tezkor menyu, vidjet, Siri, Assistant): `resolveLaunch`
/// qarori ilovaning HAQIQIY routerida `app.dart` dagidek bajariladi (`push` —
/// ustiga, `go` — pastki menyu bo'limi). Tarmoq soxta — production'ga hech
/// narsa ketmaydi.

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

class _Session extends SessionController {
  _Session(this.role);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'me', 'role': role, 'name': 'Sinov Foydalanuvchi'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: role == 'client'
        ? null
        : SellerAccess.fromJson({
            'limited_access': false,
            'available_actions': {'accept_orders': true, 'secure_chat': true},
          }),
  );
}

/// Bosh sahifa, buyurtmalar va chatlar bo'sh; qolgan so'rovlar — 404.
FakeOrdersApi _api() => FakeOrdersApi({
  'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'total': 0},
  'GET /marketplace/lawyers': (_, _) => {'items': const <Object>[], 'total': 0},
  'GET /service-categories': (_, _) => const <Object>[],
  'GET /secure-chats': (_, _) => const <Object>[],
});

Future<GoRouter> _pumpApp(WidgetTester tester, {required String role, required ApiClient api}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  late GoRouter router;
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(UserSocket(api)),
        sessionProvider.overrideWith(() => _Session(role)),
        badgesProvider.overrideWith(_Badges.new),
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        consentGateProvider.overrideWith(_Satisfied.new),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          router = ref.watch(routerProvider);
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
            // AI halqasi va holat belgilari — harakatsiz (sahifa tinchiydi).
            builder: (context, child) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
            routerConfig: router,
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// `app.dart` dagi darvozaning navigatsiya qismi.
Future<LaunchDecision> _launch(WidgetTester tester, GoRouter router, LaunchRequest r, {bool consent = false}) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(Navigator).first));
  final decision = resolveLaunch(r, container.read(sessionProvider), consentRequired: consent);
  if (decision case LaunchOpen(:final location, :final push)) {
    if (router.state.uri.toString() != location) {
      if (push) {
        unawaited(router.push(location));
      } else {
        router.go(location);
      }
    }
    await tester.pumpAndSettle();
  }
  return decision;
}

int _selectedTab(WidgetTester tester) => tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  group('client', () {
    testWidgets('quick action "Emergency help" opens SOS above Home; back returns Home', (tester) async {
      final router = await _pumpApp(tester, role: 'client', api: _api());
      expect(router.state.uri.path, Routes.clientHome);

      await _launch(tester, router, LaunchRequest.fromQuickAction('qa_sos')!);
      expect(tester.takeException(), isNull);
      expect(find.byType(SosScreen), findsOneWidget);
      expect(router.state.uri.path, Routes.sos);
      expect(router.canPop(), isTrue);

      // Yana bosilsa (o'sha sahifa ochiq) — ikkinchi nusxa qo'yilmaydi.
      await _launch(tester, router, const LaunchRequest.open(LaunchKey.sos));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(SosScreen), findsNothing);
      expect(router.state.uri.path, Routes.clientHome);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('"My orders" switches to the orders tab (go), even from a page above', (tester) async {
      final router = await _pumpApp(tester, role: 'client', api: _api());
      await _launch(tester, router, const LaunchRequest.open(LaunchKey.sos));
      expect(router.canPop(), isTrue);

      await _launch(tester, router, const LaunchRequest.open(LaunchKey.orders, source: LaunchSource.shortcut));
      expect(tester.takeException(), isNull);
      expect(router.state.uri.path, Routes.orders);
      expect(find.byType(OrdersScreen), findsOneWidget);
      expect(_selectedTab(tester), 3);
      expect(router.canPop(), isFalse, reason: 'a tab, not a page pushed above SOS');
    });

    testWidgets('a Siri question opens TH AI, which asks it in a new chat', (tester) async {
      final api = _api();
      final router = await _pumpApp(tester, role: 'client', api: api);
      const question = "Ishdan bo'shatishdi, nima qilay?";
      final decision = await _launch(
        tester,
        router,
        LaunchRequest.fromNative({'to': 'ai', 'source': 'intent', 'q': question})!,
      );
      expect(decision, isA<LaunchOpen>());
      expect(Uri.parse((decision as LaunchOpen).location).path, Routes.ai);
      expect(tester.takeException(), isNull);
      expect(find.byType(AiChatScreen), findsOneWidget);
      expect(router.state.uri.path, Routes.aiChat('new'));
      expect(router.state.uri.queryParameters['q'], question);
    });

    testWidgets('consents not accepted yet: "My orders" waits, nothing moves', (tester) async {
      final router = await _pumpApp(tester, role: 'client', api: _api());
      final d = await _launch(tester, router, const LaunchRequest.open(LaunchKey.orders), consent: true);
      expect(d, const LaunchWait());
      expect(router.state.uri.path, Routes.clientHome);
    });
  });

  group('advocate', () {
    testWidgets('the SOS widget lands on the cabinet with a notice, the navigator stays whole', (tester) async {
      final router = await _pumpApp(tester, role: 'advokat', api: FakeOrdersApi({}));
      unawaited(router.push(Routes.onboarding));
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);

      final d = await _launch(tester, router, const LaunchRequest.open(LaunchKey.sos));
      expect(d, const LaunchOpen(Routes.cabinet, push: false, notice: true));
      expect(tester.takeException(), isNull);
      expect(router.state.uri.path, Routes.cabinet);
      expect(find.byType(CabinetScreen), findsOneWidget);
      expect(router.canPop(), isFalse);

      // Keyin o'z bo'limi (ustiga) — orqaga yo'l bilan.
      await _launch(tester, router, LaunchRequest.fromQuickAction('qa_cases')!);
      expect(router.state.uri.path, Routes.cases);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(tester.takeException(), isNull);
    });
  });
}
