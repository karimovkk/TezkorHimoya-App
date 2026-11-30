import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

class _Session extends SessionController {
  _Session(this.role, {this.secureChat = true});

  final String role;
  final bool secureChat;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'me', 'role': role}),
    seller: role == 'client'
        ? null
        : SellerAccess.fromJson({
            'limited_access': false,
            'available_actions': {'accept_orders': true, 'secure_chat': secureChat},
          }),
  );
}

/// Har sahifada nomi va [_targets] ga `openRoute` tugmalari.
const _targets = ['/a', '/b', '/c', '/s/chats/r1', Routes.orders];

Widget _page(String name) => Builder(
  builder: (context) => Scaffold(
    appBar: AppBar(title: Text('PAGE $name')),
    body: ListView(
      children: [for (final t in _targets) TextButton(onPressed: () => openRoute(context, t), child: Text('open $t'))],
    ),
  ),
);

Future<GoRouter> _pump(WidgetTester tester, _Session session) async {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => _page('home')),
      for (final p in ['/a', '/b', '/c', Routes.orders]) GoRoute(path: p, builder: (_, _) => _page(p)),
      GoRoute(path: '/s/chats/:roomId', builder: (_, s) => _page('room ${s.pathParameters['roomId']}')),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(() => session)],
      child: MaterialApp.router(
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

Future<void> _open(WidgetTester tester, String target) async {
  await tester.tap(find.text('open $target').hitTestable());
  await tester.pumpAndSettle();
}

/// Ildiz navigatoridagi sahifalar (pastdan yuqoriga).
List<String> _stack(WidgetTester tester) => [
  for (final e in find.byType(AppBar, skipOffstage: false).evaluate())
    ((e.widget as AppBar).title! as Text).data!.replaceFirst('PAGE ', ''),
];

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('two pages that open each other return instead of stacking copies', (tester) async {
    final router = await _pump(tester, _Session('client'));
    await _open(tester, '/a');
    await _open(tester, '/b');
    expect(_stack(tester), ['home', '/a', '/b']);
    expect(routeBelowTop(router.routerDelegate.currentConfiguration), '/a');

    // "/b" dan yana "/a" — ostidagi o'sha sahifaga qaytadi (yangi nusxa emas).
    await _open(tester, '/a');
    expect(_stack(tester), ['home', '/a']);
    expect(router.state.uri.path, '/a');
    expect(router.canPop(), isTrue, reason: 'the way back home stays');
    await _open(tester, '/b');
    await _open(tester, '/a');
    await _open(tester, '/b');
    expect(_stack(tester), ['home', '/a', '/b'], reason: 'back and forth never grows the stack');

    // Ostida bo'lmagan sahifa — odatdagidek ustiga.
    await _open(tester, '/c');
    await _open(tester, '/a');
    expect(_stack(tester), ['home', '/a', '/b', '/c', '/a']);
  });

  testWidgets('a tab root opens with go (the tab itself, no pushed copy)', (tester) async {
    final router = await _pump(tester, _Session('client'));
    await _open(tester, '/a');
    await _open(tester, Routes.orders);
    expect(router.state.uri.path, Routes.orders);
    expect(_stack(tester), [Routes.orders]);
    expect(router.canPop(), isFalse);
  });

  testWidgets('a page the account cannot open is not pushed: "closed" notice, the page stays', (tester) async {
    // Advokat kabinetida `secure_chat` yopiq: router chatni kabinetga (tab ildiziga) yo'naltirardi —
    // `push` bilan bu go_router'da qobiqni ikkinchi marta qo'yib, navigatorni buzadi.
    final router = await _pump(tester, _Session('advokat', secureChat: false));
    await _open(tester, '/a');
    await _open(tester, Routes.sellerChat('r1'));
    expect(tester.takeException(), isNull);
    expect(router.state.uri.path, '/a');
    expect(_stack(tester), ['home', '/a']);
    expect(find.text(l.commonPageClosed), findsOneWidget);
  });

  testWidgets('an open chat still opens above the page', (tester) async {
    final router = await _pump(tester, _Session('advokat'));
    await _open(tester, '/a');
    await _open(tester, Routes.sellerChat('r1'));
    expect(router.state.uri.path, Routes.sellerChat('r1'));
    expect(_stack(tester), ['home', '/a', 'room r1']);
    expect(find.text(l.commonPageClosed), findsNothing);
  });
}
