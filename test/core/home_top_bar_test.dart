import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';

class _AdvocateSession extends SessionController {
  _AdvocateSession([this.name = 'Dilnoza Rahimova']);

  final String name;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-adv', 'role': 'advokat', 'name': name, 'lexgo_id': 'TH-200001'}),
  );
}

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Aziz Karimov', 'lexgo_id': 'TH-100245'}),
  );
}

class _FixedSession extends SessionController {
  _FixedSession(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;
}

class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

class _ChatBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(chats: 120);
}

Future<void> _pump(
  WidgetTester tester, {
  required bool verified,
  String name = 'Dilnoza Rahimova',
  bool client = false,
  bool chats = false,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(client ? _ClientSession.new : () => _AdvocateSession(name)),
        badgesProvider.overrideWith(chats ? _ChatBadges.new : _NoBadges.new),
      ],
      child: MaterialApp(
        locale: const Locale('uz'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SafeArea(child: HomeTopBar(verified: verified)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  Finder menu() => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu);

  testWidgets('the header shows no name, ID or role; the side menu does, with the seal when verified', (tester) async {
    await _pump(tester, verified: true);
    expect(find.textContaining('Dilnoza'), findsNothing);
    expect(find.textContaining('TH-200001'), findsNothing);
    expect(find.text('Advokat'), findsNothing);
    expect(find.byIcon(AppIcons.verifiedFill), findsNothing);

    await tester.tap(menu());
    await tester.pumpAndSettle();
    // Advokatda ism oddiy yozuvda (2026-11-27); mijozda — katta harflarda.
    expect(find.textContaining('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text(l.commonUserId('TH-200001')), findsOneWidget);
    expect(find.textContaining('Advokat'), findsNothing, reason: 'the role is not shown');
    expect(find.byIcon(AppIcons.verifiedFill), findsOneWidget);
  });

  testWidgets('avatar, name and ID sit in the middle of the panel (also with a short name)', (tester) async {
    // Qisqa ism: matn panelni to'ldirmaydi — blok o'zi markazda turishi kerak.
    await _pump(tester, verified: false, name: 'Ali Vali');
    await tester.tap(menu());
    await tester.pumpAndSettle();
    // Ekran 360 pt → panel 288 pt (80%), o'rtasi 144.
    const middle = 360 * 0.8 / 2;
    expect(tester.getCenter(find.text('AV')).dx, closeTo(middle, 1));
    expect(tester.getCenter(find.text('Ali Vali')).dx, closeTo(middle, 1));
    expect(tester.getCenter(find.text(l.commonUserId('TH-200001'))).dx, closeTo(middle, 1));
  });

  testWidgets('client: "Messages" sits in the header (moved out of the tab bar) with the unread count', (tester) async {
    await _pump(tester, verified: false, client: true, chats: true);
    final button = find.byType(ChatsButton);
    expect(button, findsOneWidget);
    expect(find.byTooltip(l.chatTitle), findsOneWidget);
    expect(find.descendant(of: button, matching: find.text('99+')), findsOneWidget);
    // Tartib: yordam, xabarlar, bildirishnomalar.
    final support = tester.getCenter(find.byTooltip(l.commonSupport)).dx;
    final chats = tester.getCenter(button).dx;
    final bell = tester.getCenter(find.byType(NotificationBell)).dx;
    expect(support < chats && chats < bell, isTrue);
  });

  testWidgets('advocate (2026-11-21): "Messages" sits in the header too, with the unread count', (tester) async {
    await _pump(tester, verified: false, chats: true);
    final button = find.byType(ChatsButton);
    expect(button, findsOneWidget);
    expect(find.descendant(of: button, matching: find.text('99+')), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
    final support = tester.getCenter(find.byTooltip(l.commonSupport)).dx;
    final chats = tester.getCenter(button).dx;
    final bell = tester.getCenter(find.byType(NotificationBell)).dx;
    expect(support < chats && chats < bell, isTrue);
  });

  group('advocate chats button (real router)', () {
    SessionState seller({bool limited = false, bool secureChat = true}) => SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({
        'id': 'u-adv',
        'role': 'advokat',
        'name': 'Dilnoza Rahimova',
        'account_status': limited ? 'pending' : 'active',
      }),
      seller: SellerAccess.fromJson({
        'limited_access': limited,
        'available_actions': {'secure_chat': secureChat},
      }),
    );

    Future<GoRouter> pumpRouter(WidgetTester tester, SessionState state) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      Widget page(GoRouterState s) => Scaffold(body: Center(child: Text('at ${s.uri.path}')));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: SafeArea(child: HomeTopBar())),
          ),
          for (final p in [Routes.sellerChats, Routes.clientChats, Routes.onboarding, Routes.support])
            GoRoute(path: p, builder: (_, s) => page(s)),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            sessionProvider.overrideWith(() => _FixedSession(state)),
            badgesProvider.overrideWith(_NoBadges.new),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('uz'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('verified: opens the seller chat list above the page (push)', (tester) async {
      final router = await pumpRouter(tester, seller());
      await tester.tap(find.byType(ChatsButton));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerChats);
      expect(router.canPop(), isTrue);
      expect(find.byType(SellerLockSheet), findsNothing);
    });

    testWidgets('not verified: a lock sheet (not a snack bar) with "Get verified" → onboarding', (tester) async {
      final router = await pumpRouter(tester, seller(limited: true));
      await tester.tap(find.byType(ChatsButton));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/', reason: 'the closed list is never pushed');
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(SellerLockSheet), findsOneWidget);
      expect(find.text(l.sellerV3KitLockChatsTitle), findsOneWidget);
      await tester.tap(find.text(l.sellerKitMenuVerify));
      await tester.pumpAndSettle();
      expect(find.byType(SellerLockSheet), findsNothing);
      expect(router.state.uri.path, Routes.onboarding);
    });

    testWidgets('chats closed for a verified account: the sheet says so and offers support', (tester) async {
      final router = await pumpRouter(tester, seller(secureChat: false));
      await tester.tap(find.byType(ChatsButton));
      await tester.pumpAndSettle();
      expect(find.text(l.sellerV3KitLockChatsClosedTitle), findsOneWidget);
      await tester.tap(find.text(l.sellerV3KitLockSupportAction));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.support);
    });
  });

  testWidgets('no seal for an unverified advocate', (tester) async {
    await _pump(tester, verified: false);
    await tester.tap(menu());
    await tester.pumpAndSettle();
    expect(find.textContaining('Dilnoza Rahimova'), findsOneWidget);
    expect(find.byIcon(AppIcons.verifiedFill), findsNothing);
  });

  testWidgets('the menu button is one button a screen reader can press', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, verified: false);
    expect(
      tester.getSemantics(menu()),
      matchesSemantics(
        label: l.commonMenu,
        isButton: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });
}
