// «Sozlamalar» (2026-11-24, egasi: "mijozga ham, advokatga ham burger menu
// ichida hammasi bor, lekin «Sozlamalar» degan qismi — o'sha qismini ham
// qil"): sahifa va yon menyudagi yangi qator — iPhone 11 Pro o'lchamida
// (375 × 812, xavfsiz hudud 44 / 34):
//   flutter test test_preview/settings_preview_test.dart
//   → build/previews/settings_*.png
//
// Tarmoq yo'q.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/side_menu.dart';
import 'package:tezkor_himoya_app/features/profile/ui/settings_screen.dart';

import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(375, 812);

/// iPhone 11 Pro xavfsiz hududi (notch 44, uy chizig'i 34).
void _insets(WidgetTester tester, {double top = 44, double bottom = 34}) {
  final insets = FakeViewPadding(top: top * 3, bottom: bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

Future<List<Override>> _overrides(String lang, {bool seller = false}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [...(seller ? sellerBasePreviewOverrides() : basePreviewOverrides()), prefsProvider.overrideWithValue(prefs)];
}

/// «Sozlamalar» sahifasi yon menyudan ochilgandek (ostida bosh sahifa — "orqaga" ishlaydi).
Future<void> _hub(
  WidgetTester tester,
  String name, {
  bool seller = false,
  String lang = 'uz',
  bool dark = false,
  Size size = _phone,
  double textScale = 1,
  double top = 44,
  double bottom = 34,
}) async {
  _insets(tester, top: top, bottom: bottom);
  final router = GoRouter(
    initialLocation: Routes.settings,
    routes: [GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen())],
  );
  addTearDown(router.dispose);
  await savePreview(
    tester,
    'settings_$name',
    const SizedBox(),
    router: router,
    overrides: await _overrides(lang, seller: seller),
    lang: lang,
    dark: dark,
    size: size,
    textScale: textScale,
  );
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

/// Yon menyu (yangi «Sozlamalar» qatori bilan).
Future<void> _menu(WidgetTester tester, String name, {bool seller = false, String lang = 'uz'}) async {
  _insets(tester);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => showSideMenu(context, verified: seller),
                child: const Text('menu'),
              ),
            ),
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await savePreview(
    tester,
    'settings_${name}_before_open',
    const SizedBox(),
    router: router,
    overrides: await _overrides(lang, seller: seller),
    lang: lang,
    size: _phone,
  );
  await tester.tap(find.text('menu'));
  await captureCurrent(tester, 'settings_$name', frames: 4);
  // Ro'yxat oxiri: «Sozlamalar» "Yordam"dan oldin.
  await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
  await captureCurrent(tester, 'settings_${name}_end', frames: 4);
  await tester.pumpWidget(const SizedBox());
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('sahifa: mijoz va advokat', (tester) async {
    await _hub(tester, 'client');
    await _hub(tester, 'client_full', size: const Size(375, 1180));
    await _hub(tester, 'seller', seller: true);
    await _hub(tester, 'seller_dark', seller: true, dark: true);
    await _hub(tester, 'ru_320_x13', lang: 'ru', size: const Size(320, 1300), top: 20, bottom: 0, textScale: 1.3);
    await _hub(tester, 'cyrl_393_x2', lang: 'uz_Cyrl', size: const Size(393, 1700), top: 59, textScale: 2);
  });

  testWidgets('yon menyu: «Sozlamalar» qatori', (tester) async {
    await _menu(tester, 'menu_client');
    await _menu(tester, 'menu_seller', seller: true);
  });
}
