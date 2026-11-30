import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/shell/ui/client_shell.dart';

class _Client extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u1', 'role': 'client', 'name': 'Aziz Karimov', 'lexgo_id': 'TH-100245'}),
    policy: const RolePolicyState.off(),
  );
}

class _Satisfied extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;
}

/// 3 ta o'qilmagan chat (son chat bo'limi ochilmasdan keladi).
class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(notifications: 1, chats: 3);
}

Widget _page(String name) => Scaffold(appBar: AppBar(title: Text(name)));

/// `app_router.dart` dagi mijoz qobig'i shakli: 5 ta shoxcha (ilovadagi
/// tartibda), chatlar — menyudan tashqari, ustiga ochiladigan sahifalar.
GoRouter _router() => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: Routes.clientHome,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => ClientShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.clientHome,
              builder: (_, _) => const Scaffold(body: SafeArea(child: HomeTopBar())),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.lawyers, builder: (_, _) => _page('LAWYERS'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.ai, builder: (_, _) => _page('AI PAGE'))],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.orders,
              builder: (_, _) => _page('ORDERS'),
              routes: [
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, s) => _page('ORDER ${s.pathParameters['id']}'),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.clientProfile, builder: (_, _) => _page('PROFILE'))],
        ),
      ],
    ),
    GoRoute(
      path: Routes.clientChats,
      builder: (_, _) => _page('CHATS'),
      routes: [GoRoute(path: ':roomId', builder: (_, s) => _page('ROOM ${s.pathParameters['roomId']}'))],
    ),
  ],
);

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  group('router', () {
    late GoRouter router;

    setUp(() {
      final c = ProviderContainer(
        overrides: [sessionProvider.overrideWith(_Client.new), consentGateProvider.overrideWith(_Satisfied.new)],
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      router = c.read(routerProvider);
    });

    bool inShell(String location) =>
        router.configuration.findMatch(Uri.parse(location)).matches.first is ShellRouteMatch;

    test('client tabs are home, services, AI, orders and profile — in the tab bar order', () {
      final shells = router.configuration.routes.whereType<StatefulShellRoute>().toList();
      List<String> roots(StatefulShellRoute s) => [for (final b in s.branches) (b.routes.single as GoRoute).path];
      expect(roots(shells.first), Routes.clientTabs);
      expect(Routes.clientTabs, [Routes.clientHome, Routes.lawyers, Routes.ai, Routes.orders, Routes.clientProfile]);
      // Advokat menyusi (2026-11-21): Bosh sahifa, Buyurtmalar, Xizmatlarim, Profil.
      expect(roots(shells.last), Routes.sellerTabs);
      // 2026-11-23 (egasi): advokatda AI va Xizmatlarim pastki menyuda.
      expect(Routes.sellerTabs, [
        Routes.cabinet,
        Routes.sellerRequests,
        Routes.sellerAi,
        Routes.services,
        Routes.sellerProfile,
      ]);
    });

    test('seller chats are pages above the tabs (like the client), with the same paths', () {
      expect(inShell(Routes.sellerChats), isFalse);
      expect(inShell(Routes.sellerChat('r1')), isFalse);
      expect(inShell(Routes.chatJoin(seller: true, roomId: 'r1', callId: 'c1')), isFalse);
      expect(router.configuration.findMatch(Uri.parse(Routes.sellerChat('r1'))).pathParameters['roomId'], 'r1');
      expect(inShell(Routes.services), isTrue, reason: '"My services" is a tab now');
    });

    test('chats are pushed pages with the same paths; an order opens above the tab bar', () {
      expect(inShell(Routes.orders), isTrue);
      expect(inShell(Routes.clientChats), isFalse);
      expect(inShell(Routes.clientChat('r1')), isFalse);
      expect(inShell(Routes.chatJoin(seller: false, roomId: 'r1', callId: 'c1')), isFalse);
      expect(router.configuration.findMatch(Uri.parse(Routes.clientChat('r1'))).pathParameters['roomId'], 'r1');
      // Bitta buyurtma — qobiq ichidagi yo'l, lekin ildiz navigatorda (menyu ustida).
      final order = router.configuration.findMatch(Uri.parse(Routes.order('o1')));
      expect(order.pathParameters['id'], 'o1');
      expect(order.last.route.parentNavigatorKey, rootNavigatorKey);
    });
  });

  test('isTabRoot: tab roots open with go, everything else with push', () {
    for (final tab in [...Routes.clientTabs, ...Routes.sellerTabs]) {
      expect(Routes.isTabRoot(tab), isTrue, reason: tab);
    }
    expect(Routes.isTabRoot(Routes.lawyersFiltered(area: 'labor')), isTrue);
    for (final page in [
      Routes.order('o1'),
      Routes.clientChats,
      Routes.clientChat('r1'),
      Routes.notifications,
      Routes.documentRequests,
      Routes.sellerOrder('o1'),
      Routes.sellerChats,
      Routes.sellerChat('r1'),
      Routes.sellerUrgentList,
      Routes.aiChat('a1'),
    ]) {
      expect(Routes.isTabRoot(page), isFalse, reason: page);
    }
  });

  group('shell', () {
    Future<GoRouter> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final router = _router();
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [sessionProvider.overrideWith(_Client.new), badgesProvider.overrideWith(_Badges.new)],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('uz'),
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
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('the tab bar: no "Messages" tab, "Orders" in its place', (tester) async {
      final router = await pump(tester);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      final labels = [for (final d in bar.destinations) (d as NavigationDestination).label];
      expect(labels, [l.shellHome, l.shellServices, l.shellAiTab, l.shellOrders, l.shellProfile]);
      expect(labels, isNot(contains(l.shellChats)));

      await tester.tap(find.text(l.shellOrders));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.orders);
      expect(find.text('ORDERS'), findsOneWidget);
      expect(router.canPop(), isFalse, reason: 'a tab, not a pushed page');
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);
    });

    testWidgets('home header: chats button with the unread count opens the chat list above the tabs', (tester) async {
      final router = await pump(tester);
      final button = find.byType(ChatsButton);
      expect(button, findsOneWidget);
      expect(find.descendant(of: button, matching: find.text('3')), findsOneWidget);

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientChats);
      expect(find.text('CHATS'), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'the list covers the tab bar');
      expect(router.canPop(), isTrue);

      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
    });

    testWidgets('a room opened from a notification or a Live Activity returns to the same tab', (tester) async {
      final router = await pump(tester);
      await tester.tap(find.text(l.shellOrders));
      await tester.pumpAndSettle();
      router.push(Routes.clientChat('r9'));
      await tester.pumpAndSettle();
      expect(find.text('ROOM r9'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.orders);

      // Bitta buyurtma boshqa tabdan ham menyu ustida ochiladi, orqaga — o'sha tab.
      await tester.tap(find.text(l.shellHome));
      await tester.pumpAndSettle();
      router.push(Routes.order('o1'));
      await tester.pumpAndSettle();
      expect(find.text('ORDER o1'), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
    });

    testWidgets('side menu "Orders" switches to the orders tab instead of pushing a copy', (tester) async {
      final router = await pump(tester);
      await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu));
      await tester.pumpAndSettle();
      // "Mening hujjatlarim" → "Yuridik hujjatlarim" (2026-11-18).
      expect(find.text(l.profileMenuDocumentRequests), findsOneWidget);
      expect(l.profileMenuDocumentRequests, 'Yuridik hujjatlarim');
      await tester.tap(find.text(l.profileMenuOrders));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.orders);
      expect(router.canPop(), isFalse);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);
    });
  });
}
