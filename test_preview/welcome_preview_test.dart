// Xush kelibsiz sahifasi (kirmagan foydalanuvchi): flutter test
// test_preview/welcome_preview_test.dart → build/previews/welcome_*.png
//
// Yorug' va qorong'i tema, uz/ru/en, 320–430 pt eni va katta matn (×1,3, ×2).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/ui/login_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/welcome_screen.dart';

import '../test/features/auth/auth_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  Future<void> shot(
    WidgetTester tester,
    String name, {
    String lang = 'uz',
    bool dark = false,
    Size size = const Size(393, 852),
    double text = 1,
    Duration settle = const Duration(seconds: 2),
    bool login = false,
  }) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'locale': lang});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final router = GoRouter(
      initialLocation: Routes.welcome,
      routes: [
        GoRoute(
          path: Routes.welcome,
          builder: (context, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
            child: const WelcomeScreen(),
          ),
          routes: [GoRoute(path: 'login', builder: (_, _) => const LoginScreen())],
        ),
      ],
    );
    addTearDown(router.dispose);
    await savePreview(
      tester,
      name,
      const SizedBox(),
      router: router,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
      lang: lang,
      dark: dark,
      size: size,
      settle: settle,
    );
    if (login) {
      // "Kirish" — kirish sahifasi xush kelibsiz ustida: tepada "orqaga".
      final l = await AppLocalizations.delegate.load(Locale(lang));
      await tester.tap(find.text(l.authGoLogin));
      await captureCurrent(tester, '${name}_login', frames: 5);
    }
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('welcome uz', (tester) => shot(tester, 'welcome_uz', login: true));
  testWidgets('welcome uz dark', (tester) => shot(tester, 'welcome_uz_dark', dark: true, login: true));
  testWidgets(
    'welcome uz entering',
    (tester) => shot(tester, 'welcome_uz_enter', settle: const Duration(milliseconds: 560)),
  );
  testWidgets('welcome ru 320', (tester) => shot(tester, 'welcome_ru_320', lang: 'ru', size: const Size(320, 568)));
  testWidgets('welcome en 430', (tester) => shot(tester, 'welcome_en_430', lang: 'en', size: const Size(430, 932)));
  testWidgets('welcome uz 375', (tester) => shot(tester, 'welcome_uz_375', size: const Size(375, 667)));
  testWidgets('welcome en 393 dark', (tester) => shot(tester, 'welcome_en_dark', lang: 'en', dark: true));
  testWidgets('welcome uz text 1.3', (tester) => shot(tester, 'welcome_uz_text13', text: 1.3));
  testWidgets(
    'welcome ru 320 text 2',
    (tester) => shot(tester, 'welcome_ru_320_text20', lang: 'ru', size: const Size(320, 568), text: 2),
  );
  testWidgets(
    'welcome uz 320 text 1.3 dark',
    (tester) => shot(tester, 'welcome_uz_320_text13_dark', size: const Size(320, 568), text: 1.3, dark: true),
  );
}
