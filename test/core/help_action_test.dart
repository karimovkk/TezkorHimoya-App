// Sarlavhadagi «?» (2026-11-28, vazifa 28235): tizimga kirmaganda yo'q; bosilsa
// «Tushunmayapsizmi?» oynasi — «Operator bilan bog'lanish» yangi murojaatni,
// «Xato yoki taklif yuborish» — xato/taklif formasini ochadi, «Orqaga» — hech
// narsa. Haqiqiy shriftlar bilan 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / 1,3 / 2.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

class _Session extends SessionController {
  _Session(this.role);

  /// '' — tizimga kirmagan.
  final String role;

  @override
  SessionState build() => role.isEmpty
      ? const SessionState(status: AuthStatus.signedOut)
      : SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson({'id': 'me', 'role': role}),
          seller: role == 'client'
              ? null
              : SellerAccess.fromJson({
                  'limited_access': false,
                  'available_actions': {'accept_orders': true, 'secure_chat': true},
                }),
        );
}

Future<void> _pump(
  WidgetTester tester, {
  String role = 'client',
  String lang = 'uz',
  double width = 393,
  double text = 1,
}) async {
  tester.view.physicalSize = Size(width, 852) * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/page',
    routes: [
      GoRoute(
        path: '/page',
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('PAGE'), actions: const [HelpAction()]),
        ),
      ),
      GoRoute(
        path: Routes.supportNew,
        builder: (_, s) => Scaffold(body: Text('NEW ${s.uri.queryParameters['kind'] ?? 'ticket'}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(() => _Session(role))],
      child: MaterialApp.router(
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(HelpAction.buttonKey));
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('signed out: no «?» in the header', (tester) async {
    await _pump(tester, role: '');
    expect(find.byKey(HelpAction.buttonKey), findsNothing);
  });

  testWidgets('client: «?» is a 48 pt button with a tooltip; the sheet explains and offers the operator', (
    tester,
  ) async {
    await _pump(tester);
    final button = find.byKey(HelpAction.buttonKey);
    expect(button, findsOneWidget);
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.byTooltip(l.supportHelpTooltip), findsOneWidget);
    await _openSheet(tester);
    expect(find.text(l.supportHelpTitle), findsOneWidget);
    expect(find.text(l.supportHelpLead), findsOneWidget);
    expect(find.text(l.supportHelpOperator), findsOneWidget);
    expect(find.text(l.supportHelpFeedback), findsOneWidget);
  });

  testWidgets('«Operator bilan bog\'lanish» opens a new support ticket', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await tester.tap(find.text(l.supportHelpOperator));
    await tester.pumpAndSettle();
    expect(find.text(l.supportHelpTitle), findsNothing);
    expect(find.text('NEW ticket'), findsOneWidget);
  });

  testWidgets('«Xato yoki taklif yuborish» opens the feedback form (lawyer too)', (tester) async {
    await _pump(tester, role: 'advokat');
    await _openSheet(tester);
    final link = find.byKey(const ValueKey('help-feedback'));
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('NEW feedback'), findsOneWidget);
  });

  testWidgets('«Orqaga» closes the sheet and stays on the page', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await tester.tap(find.text(l.commonBack));
    await tester.pumpAndSettle();
    expect(find.text(l.supportHelpTitle), findsNothing);
    expect(find.text('PAGE'), findsOneWidget);
  });

  testWidgets('320 pt with enlarged text: no «?», the page title keeps its room', (tester) async {
    await _pump(tester, width: 320, text: 1.3);
    expect(find.byKey(HelpAction.buttonKey), findsNothing);
    await _pump(tester, width: 320);
    expect(find.byKey(HelpAction.buttonKey), findsOneWidget);
    await _pump(tester, width: 375, text: 2);
    expect(find.byKey(HelpAction.buttonKey), findsOneWidget);
  });

  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);
    for (final width in [320.0, 375.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final text in [1.0, 1.3, 2.0]) {
          testWidgets('$width × $lang × $text: the sheet fits, nothing overflows', (tester) async {
            await _pump(tester, lang: lang, width: width, text: text);
            if (width < 360 && text > 1) {
              expect(find.byKey(HelpAction.buttonKey), findsNothing);
              return;
            }
            await _openSheet(tester);
            expect(tester.takeException(), isNull);
            final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
            final link = tester.getRect(find.byKey(const ValueKey('help-feedback')));
            expect(link.left, greaterThanOrEqualTo(0));
            expect(link.right, lessThanOrEqualTo(screen.width));
          });
        }
      }
    }
  });
}
