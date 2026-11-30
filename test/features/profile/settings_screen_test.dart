// «Sozlamalar» sahifasi (2026-11-24): ko'k bosh (glif, sarlavha, bitta gap),
// glifli guruh kartalari (kulrang KATTA HARF sarlavha va "shablon" qatorlar
// yo'q), mijoz va advokatda "Shaxsiy ma'lumotlar" manzili, xavfsizlik holati,
// til va mavzu izohi, har qator o'z sahifasini ochadi, "orqaga", "Harakatni
// kamaytirish"; haqiqiy shriftlar bilan 320–430 pt × uz / uz_Cyrl / ru / en ×
// matn ×1 / ×1,3 / ×2 — hech narsa kesilmaydi, so'z bo'linmaydi, bosiladigan
// joy ≥ 48 pt. Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/presence_settings_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/settings_screen.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart' show appLockTestOverrides, fakeLockConfig;
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;
}

SessionState _client({bool tfa = false}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': 'c1',
    'role': 'client',
    'name': 'Aziz Karimov',
    'lexgo_id': 'TH-100245',
    'two_factor_enabled': tfa,
  }),
);

SessionState _seller({bool limited = false, String role = 'advokat'}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': 's1',
    'role': role,
    'name': 'Dilnoza Rahimova',
    'lexgo_id': 'TH-200118',
    'account_status': limited ? 'pending' : 'active',
  }),
  seller: SellerAccess.fromJson({
    'limited_access': limited,
    'available_actions': {'accept_orders': !limited, 'secure_chat': !limited},
  }),
);

/// Sozlamalar ichidan ochiladigan sahifalar (har biri o'z manzilini ko'rsatadi).
const _targets = [
  Routes.settingsProfile,
  Routes.sellerProfileEdit,
  Routes.settingsSecurity,
  Routes.settingsOtpChannel,
  Routes.settingsSessions,
  Routes.settingsLanguage,
  Routes.settingsNotifications,
  Routes.settingsLegal,
];

/// Bosh sahifadan «Sozlamalar» ochiladi (ustiga — ilovadagidek, "orqaga" ishlaydi).
Future<GoRouter> _pump(
  WidgetTester tester,
  SessionState state, {
  Size size = const Size(393, 852),
  double text = 1,
  String lang = 'uz',
  bool dark = false,
  bool reduce = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  if (reduce) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  SharedPreferences.setMockInitialValues({'locale': lang});
  final prefs = Prefs(await SharedPreferences.getInstance());
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: Builder(
              builder: (context) =>
                  TextButton(onPressed: () => context.push(Routes.settings), child: const Text('open')),
            ),
          ),
        ),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      for (final p in _targets)
        GoRoute(
          path: p,
          builder: (_, s) => Scaffold(body: Center(child: Text('at ${s.uri}'))),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(() => _Session(state)),
        prefsProvider.overrideWithValue(prefs),
        ...(overrides.isEmpty ? appLockTestOverrides() : overrides),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return router;
}

/// Sahifadagi qatorlar (tepadan pastga): nomi va izohi.
List<(String, String?)> _rows(WidgetTester tester) => [
  for (final r in tester.widgetList<SettingsRow>(find.byType(SettingsRow))) (r.title, r.subtitle),
];

/// «Onlayn holatim» (MD 2026-11-26 §9) uchun soxta ombor: tarmoq yo'q.
class _PresenceRepo extends ProfileRepository {
  _PresenceRepo({this.fail = false}) : super(ProfileApi(ApiClient(tokens: SecureStore())));

  bool visible = true;
  bool fail;
  final patches = <bool>[];

  @override
  Future<bool> presenceVisible() async => visible;

  @override
  Future<bool> setPresenceVisible(bool v) async {
    patches.add(v);
    if (fail) throw StateError('refused');
    visible = v;
    return v;
  }
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('client: hero with the gear, three glyph groups (no grey capitals), rows in order', (tester) async {
    // Baland ekran: dangasa ro'yxatning hamma guruhi quriladi.
    await _pump(tester, _client(), size: const Size(393, 1400));
    expect(find.byType(SettingsHero), findsOneWidget);
    expect(find.byType(SettingsGear), findsOneWidget);
    expect(find.text(l.settingsHubTitle), findsOneWidget);
    expect(find.text(l.settingsHubLead), findsOneWidget);
    // Guruhlar — qalin nom, kulrang KATTA HARF emas ("shablon" ko'rinish yo'q, 2026-11-24 qoidasi).
    for (final g in [l.settingsHubGroupAccount, l.settingsHubGroupApp, l.settingsHubGroupLegal]) {
      expect(find.text(g), findsOneWidget, reason: g);
      expect(find.text(g.toUpperCase()), findsNothing, reason: '$g: no grey capitals');
    }
    expect(find.byType(MenuGroup), findsNothing, reason: 'not the template list with an uppercase caption');
    expect(find.byType(SettingsGroup), findsNWidgets(3));
    expect(_rows(tester), [
      (l.profileMenuPersonal, l.settingsHubPersonalHint),
      (l.securityTitle, l.securityStatusOff),
      (l.profileMenuOtpChannel, l.settingsHubOtpHint),
      (l.profileMenuSessions, l.settingsHubSessionsHint),
      (l.profileMenuLanguage, "${l.langNameUz} · ${l.profileThemeLight}"),
      (l.profileMenuNotifications, l.settingsHubNotificationsHint),
      (l.profileMenuLegal, l.settingsHubLegalHint),
      // App Store 5.1.1(v): hisobni o'chirish — hamma rolda (2026-11-27).
      (l.profileDataDeleteButton, l.profileDataDeleteText),
    ]);
    // Glif belgilar fonsiz (IconTile), "Xavfsizlik" o'chiq — ogohlantiruvchi qalqon.
    final security = find.ancestor(of: find.text(l.securityTitle), matching: find.byType(SettingsRow));
    final tile = tester.widget<IconTile>(find.descendant(of: security, matching: find.byType(IconTile)));
    expect(tile.icon, AppIcons.shieldWarning);
    expect(tester.takeException(), isNull);
  });

  testWidgets('client: every row opens its own page above the hub; back returns to the hub', (tester) async {
    for (final (title, route) in [
      (l.profileMenuPersonal, Routes.settingsProfile),
      (l.securityTitle, Routes.settingsSecurity),
      (l.profileMenuOtpChannel, Routes.settingsOtpChannel),
      (l.profileMenuSessions, Routes.settingsSessions),
      (l.profileMenuLanguage, Routes.settingsLanguage),
      (l.profileMenuNotifications, Routes.settingsNotifications),
      (l.profileMenuLegal, Routes.settingsLegal),
    ]) {
      final router = await _pump(tester, _client(), size: const Size(393, 1400));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, route, reason: title);
      expect(find.text('at $route'), findsOneWidget, reason: title);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget, reason: '$title: back to the hub');
    }
  });

  testWidgets('advokat (also not verified): "Personal info" opens the lawyer profile editor', (tester) async {
    for (final state in [_seller(), _seller(limited: true), _seller(role: 'yurist')]) {
      final router = await _pump(tester, state);
      await tester.tap(find.text(l.profileMenuPersonal));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerProfileEdit);
      expect(find.text('at ${Routes.sellerProfileEdit}'), findsOneWidget);
    }
  });

  testWidgets('security status: 2FA on — a check shield and "2FA is on"; app lock on — "App lock is on"', (
    tester,
  ) async {
    await _pump(tester, _client(tfa: true));
    final security = find.ancestor(of: find.text(l.securityTitle), matching: find.byType(SettingsRow));
    expect(tester.widget<SettingsRow>(security).subtitle, l.securityStatusTfa);
    expect(
      tester.widget<IconTile>(find.descendant(of: security, matching: find.byType(IconTile))).icon,
      AppIcons.shieldCheck,
    );

    await _pump(
      tester,
      _client(),
      overrides: appLockTestOverrides(config: fakeLockConfig(uid: 'c1')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SettingsRow>(find.ancestor(of: find.text(l.securityTitle), matching: find.byType(SettingsRow)))
          .subtitle,
      l.securityStatusLock,
    );
  });

  testWidgets('language and theme: the current language in its own name and the theme', (tester) async {
    await _pump(tester, _client(), lang: 'ru');
    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(_rows(tester)[4], (ru.profileMenuLanguage, '${ru.langNameRu} · ${ru.profileThemeLight}'));
  });

  testWidgets('the gear turns once on entry and then stands still (no frames); reduce motion — no turn', (
    tester,
  ) async {
    await _pump(tester, _client());
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'idle after the entry');
    expect(
      find.descendant(of: find.byType(SettingsGear), matching: find.byType(Transform)),
      findsWidgets,
      reason: 'the entry turn',
    );

    await _pump(tester, _client(), reduce: true);
    expect(find.descendant(of: find.byType(SettingsGear), matching: find.byType(Transform)), findsNothing);
    expect(find.descendant(of: find.byType(SettingsGear), matching: find.byType(Image)), findsOneWidget);
  });

  testWidgets('back from the hero returns to where the hub was opened', (tester) async {
    final router = await _pump(tester, _client());
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
    expect(find.text('open'), findsOneWidget);
  });

  group('real fonts', () {
    setUpAll(loadPreviewFonts);

    /// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
    void expectWhole(WidgetTester tester, String why) {
      expect(tester.takeException(), isNull, reason: '$why: layout error (overflow?)');
      for (final e in find.descendant(of: find.byType(SettingsScreen), matching: find.byType(RichText)).evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        if (!p.attached || !p.hasSize) continue;
        final s = p.text.toPlainText();
        expect(p.didExceedMaxLines, isFalse, reason: '$why: "$s" is cut');
        expect(s.contains('…'), isFalse, reason: '$why: "$s" has an ellipsis');
        expect(
          p.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(p.size.width + 0.5),
          reason: '$why: "$s" splits a word',
        );
      }
    }

    for (final width in [320.0, 375.0, 393.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        testWidgets('${width.toInt()} pt, $lang × 1 / 1.3 / 2: nothing cut, words whole, targets ≥ 48 pt', (
          tester,
        ) async {
          for (final text in [1.0, 1.3, 2.0]) {
            final why = '${width.toInt()} pt, $lang, ×$text';
            // Baland ekran: dangasa ro'yxatning hamma qatori quriladi.
            await _pump(tester, _seller(), size: Size(width, 2000), text: text, lang: lang);
            expectWhole(tester, why);
            for (final r in find.byType(SettingsRow).evaluate()) {
              expect(r.size!.height, greaterThanOrEqualTo(48), reason: '$why: row height');
            }
            final handle = tester.ensureSemantics();
            await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: why);
            handle.dispose();
          }
        });
      }
    }

    testWidgets('dark theme, 320 pt, ×2, ru: nothing cut', (tester) async {
      await _pump(tester, _client(), size: const Size(320, 2000), text: 2, lang: 'ru', dark: true);
      expectWhole(tester, 'dark ru 320 ×2');
    });
  });

  group('presence toggle (MD 2026-11-26 §9)', () {
    List<Override> with_(_PresenceRepo repo) => [
      ...appLockTestOverrides(),
      presenceSettingsEnabledProvider.overrideWithValue(true),
      profileRepositoryProvider.overrideWithValue(repo),
    ];

    testWidgets('not shown when the setting is not read (tests, old backend)', (tester) async {
      await _pump(tester, _client(), size: const Size(393, 1400));
      expect(find.byKey(const ValueKey('settings-presence')), findsNothing);
    });

    testWidgets('server value is shown; tapping hides presence (PATCH false), again — shows', (tester) async {
      final repo = _PresenceRepo();
      await _pump(tester, _client(), size: const Size(393, 1400), overrides: with_(repo));
      final row = find.byKey(const ValueKey('settings-presence'));
      expect(row, findsOneWidget);
      expect(find.text(l.settingsHubPresenceOn), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(repo.patches, [false]);
      expect(find.text(l.settingsHubPresenceOff), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(repo.patches, [false, true]);
      expect(find.text(l.settingsHubPresenceOn), findsOneWidget);
    });

    testWidgets('refused PATCH reverts and says so', (tester) async {
      final repo = _PresenceRepo(fail: true);
      await _pump(tester, _seller(), size: const Size(393, 1400), overrides: with_(repo));
      await tester.tap(find.byKey(const ValueKey('settings-presence')));
      await tester.pumpAndSettle();
      expect(find.text(l.settingsHubPresenceOn), findsOneWidget);
      expect(find.text(l.settingsHubPresenceFailed), findsOneWidget);
    });

    testWidgets('320 pt × large text: nothing cut', (tester) async {
      for (final lang in ['uz', 'ru', 'en']) {
        await _pump(
          tester,
          _client(),
          size: const Size(320, 2400),
          text: 2,
          lang: lang,
          overrides: with_(_PresenceRepo()),
        );
        expect(find.byKey(const ValueKey('settings-presence')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: lang);
      }
    });
  });
}
