// Bosh sahifa ko'rinishi: flutter test test_preview/home_preview_test.dart
// → build/previews/home_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/home_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('home', (tester) async {
    // test_preview/ — test papkasi emas, lekin bu ham test.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final overrides = [...basePreviewOverrides(), ...homePreviewOverrides(), prefsProvider.overrideWithValue(prefs)];
    await savePreview(tester, 'home_top', const HomeScreen(), overrides: overrides, size: const Size(393, 1500));
    // 2026-11-28, egasi: "iPhone 11 Pro kichik — hamma qismni ko'r, qisilib g'alati bo'lib qolmasin".
    await savePreview(tester, 'home_375', const HomeScreen(), overrides: overrides, size: const Size(375, 2300));
    await savePreview(tester, 'home_dark', const HomeScreen(), overrides: overrides, dark: true);
    // "Xizmatlar" kartalari va AI maydoni yo'riqnomasi tor va keng ekranda, ru/en (2026-11-18).
    await savePreview(
      tester,
      'home_top_320_ru',
      const HomeScreen(),
      overrides: overrides,
      lang: 'ru',
      size: const Size(320, 1300),
    );
    await savePreview(
      tester,
      'home_top_430_en_dark',
      const HomeScreen(),
      overrides: overrides,
      lang: 'en',
      dark: true,
      size: const Size(430, 1300),
    );
    // Eng tor ekran va tizim matni ×2 (2026-11-21): 3 ustunda so'z bo'linardi — "Xizmatlar" 2 ustunda.
    await savePreview(
      tester,
      'home_top_320x2',
      const HomeScreen(),
      overrides: overrides,
      size: const Size(320, 2200),
      textScale: 2,
    );

    // Sarlavhadagi burger → yon menyu (yorug' va qorong'i).
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final burger = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu);
    await savePreview(tester, 'home_header', const HomeScreen(), overrides: overrides);
    await tester.tap(burger);
    await captureCurrent(tester, 'home_side_menu');
    await savePreview(tester, 'home_side_menu_dark_base', const HomeScreen(), overrides: overrides, dark: true);
    await tester.tap(burger);
    await captureCurrent(tester, 'home_side_menu_dark');
  });
}
