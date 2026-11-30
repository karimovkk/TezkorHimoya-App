import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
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
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';

import '../../../test_preview/fakes/doc_viewer_fakes.dart';

// Hujjat ko'ruvchisi yo'li: hamma holatda ochiq (kirmagan, rozilik kutilmoqda,
// xodim, tasdiqlanmagan advokat), tashqi havolalar uni ocha olmaydi; ilovaning
// HAQIQIY routerida — ildiz navigatorida, pastki menyusiz; `extra` siz — o'zini yopadi.

AppUser _user(String role, {String status = 'active'}) =>
    AppUser.fromJson({'id': 'u1', 'role': role, 'account_status': status, 'phone': '+998901234567'});

SessionState _signedIn(AppUser u) =>
    SessionState(status: AuthStatus.signedIn, user: u, policy: const RolePolicyState.off());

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

class _Client extends SessionController {
  @override
  SessionState build() => _signedIn(_user('client'));
}

/// Tarmoq o'rnida: hamma so'rov — 404 (production'ga hech narsa ketmaydi).
class _NoNetwork extends ApiClient {
  _NoNetwork() : super(tokens: SecureStore());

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
  }) async => throw ApiError(404, message: 'Not Found');
}

Future<GoRouter> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  final api = _NoNetwork();
  late GoRouter router;
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(UserSocket(api)),
        sessionProvider.overrideWith(_Client.new),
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
            routerConfig: router,
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  group('redirect', () {
    String? go(SessionState s, {bool consent = false}) =>
        appRedirect(session: s, consentRequired: consent, path: Routes.docViewer);

    test('the viewer is open in every auth state and role', () {
      expect(Routes.docViewer, '/doc-view');
      expect(go(const SessionState(status: AuthStatus.signedOut)), isNull, reason: 'registration consent links');
      expect(go(_signedIn(_user('client'))), isNull);
      expect(go(_signedIn(_user('advokat'))), isNull);
      expect(go(_signedIn(_user('yurist'))), isNull);
      expect(go(_signedIn(_user('advokat_tashkiloti'))), isNull);
      expect(go(_signedIn(_user('advokat', status: 'pending'))), isNull, reason: 'limited seller cabinet');
      expect(go(_signedIn(_user('call_center'))), isNull, reason: 'staff');
      expect(go(_signedIn(_user('client')), consent: true), isNull, reason: 'consent gate documents');
      expect(go(_signedIn(_user('advokat')), consent: true), isNull);
      expect(sellerLimitedAllows(Routes.docViewer, AppRole.lawyer), isTrue);
      // Ilova ochilishi tugaguncha — hamma kabi splash.
      expect(
        appRedirect(
          session: _signedIn(_user('client')),
          consentRequired: false,
          path: Routes.docViewer,
          introDone: false,
        ),
        Routes.splash,
      );
    });

    test('external launch links cannot open the viewer', () {
      final client = _signedIn(_user('client'));
      expect(isLiveRoute(Routes.docViewer), isFalse);
      expect(liveRouteTarget(Routes.docViewer, client), isNull);
      final live = LaunchRequest.fromUri(Uri.parse('tezkorhimoya://live?route=%2Fdoc-view'))!;
      expect(resolveLaunch(live, client, consentRequired: false), isA<LaunchIgnore>());
      final open = LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open?to=doc-view'))!;
      expect(open.key, LaunchKey.home);
      for (final key in LaunchKey.values) {
        for (final user in [_user('client'), _user('advokat')]) {
          expect(launchRouteFor(key, user), isNot(startsWith(Routes.docViewer)));
        }
      }
    });
  });

  testWidgets('the real router opens the viewer above the tab bar; back returns home', (tester) async {
    final router = await _pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);

    final context = tester.element(find.byType(HomeScreen));
    var closed = false;
    unawaited(
      openDocViewer(
        context,
        const DocViewerArgs(title: docViewerLatnTitle, source: DocSource.text(docViewerLatnText)),
      ).then((_) => closed = true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    // Oddiy sahifa (GoRouter yo'li emas — `extra` yo'qolmasin): ildiz navigatorida,
    // nomi — [Routes.docViewer]; manzil satri o'zgarmaydi.
    final route = ModalRoute.of(tester.element(find.byType(DocViewerScreen)))!;
    expect(route.settings.name, Routes.docViewer);
    expect(route.navigator, same(Navigator.of(context, rootNavigator: true)));
    expect(router.routerDelegate.currentConfiguration.uri.path, Routes.clientHome);
    // To'liq sahifa: pastki menyu ko'rinmaydi va bosilmaydi.
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.tap(
      find.byTooltip(MaterialLocalizations.of(tester.element(find.byType(DocViewerScreen))).backButtonTooltip),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(closed, isTrue);
  });

  testWidgets('a router refresh (session, consent, app resumed) keeps the open document; back still completes', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    final context = tester.element(find.byType(HomeScreen));
    var closed = false;
    unawaited(
      openDocViewer(
        context,
        const DocViewerArgs(title: docViewerLatnTitle, source: DocSource.text(docViewerLatnText)),
      ).then((_) => closed = true),
    );
    await tester.pumpAndSettle();
    expect(find.text(docViewerLatnTitle), findsOneWidget);

    // Avval (`push` + `extra`) yangilangandan keyin `extra` yo'qolardi — bo'sh sahifa.
    router.refresh();
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(tester.widget<DocViewerScreen>(find.byType(DocViewerScreen)).args, isNotNull);
    expect(find.text(docViewerLatnTitle), findsOneWidget);
    expect(find.byType(DocSheet), findsWidgets);

    await tester.tap(
      find.byTooltip(MaterialLocalizations.of(tester.element(find.byType(DocViewerScreen))).backButtonTooltip),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(closed, isTrue, reason: 'openDocViewer completes (callers reset their "viewing" guard)');
  });

  testWidgets('arguments that disappear later keep the document on screen', (tester) async {
    const args = DocViewerArgs(title: docViewerLatnTitle, source: DocSource.text(docViewerLatnText));
    Widget app(DocViewerArgs? a) => MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: DocViewerScreen(args: a),
    );
    await tester.pumpWidget(app(args));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(null));
    await tester.pumpAndSettle();
    expect(find.text(docViewerLatnTitle), findsOneWidget);
    expect(find.byType(DocSheet), findsWidgets);
  });

  testWidgets('the real router: the viewer without arguments closes itself', (tester) async {
    final router = await _pumpApp(tester);
    unawaited(router.push(Routes.docViewer));
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, Routes.clientHome);
  });
}
