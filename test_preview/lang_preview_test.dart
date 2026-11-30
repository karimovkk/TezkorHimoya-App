// Til tanlash va o'zbek yozuvlari (eski / yangi lotin, kirill) ko'rinishi:
//   flutter test test_preview/lang_preview_test.dart
//   → build/previews/lang_*.png
//
// Til va mavzu sahifasi, kirish sahifasidagi til oynasi va mavjud ekranlar
// (bosh sahifa, profil, SOS) kirill va yangi lotinda — matnlar sig'ishini
// tekshirish uchun. Tarmoq yo'q.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/ui/login_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/language_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';

import '../test/features/auth/auth_fakes.dart';
import 'fakes/base_fakes.dart';
import 'fakes/home_fakes.dart';
import 'fakes/profile_fakes.dart';
import 'fakes/sos_fakes.dart';
import 'preview_harness.dart';

/// Saqlangan til [lang] bo'lgan `Prefs` (tanlagichlar shu tilni belgilaydi).
Future<Prefs> _prefs(String lang) async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'flutter.locale': lang});
  return Prefs(await SharedPreferences.getInstance());
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  // ── Til va mavzu sahifasi
  for (final (lang, dark, width) in const [
    ('uz', false, 393.0),
    ('uz', true, 393.0),
    ('uz', false, 320.0),
    ('uz_Latn', false, 393.0),
    ('uz_Cyrl', false, 393.0),
    ('uz_Cyrl', true, 320.0),
    ('ru', false, 393.0),
    ('en', false, 320.0),
  ]) {
    final name = 'lang_screen_$lang${dark ? '_dark' : ''}_${width.round()}';
    testWidgets(name, (tester) async {
      final prefs = await _prefs(lang);
      await savePreview(
        tester,
        name,
        const LanguageScreen(),
        overrides: [prefsProvider.overrideWithValue(prefs)],
        lang: lang,
        dark: dark,
        size: Size(width, 852),
      );
    });
  }

  // ── Kirish sahifasi va til oynasi
  for (final (lang, dark, width) in const [
    ('uz', false, 393.0),
    ('uz', true, 393.0),
    ('uz_Cyrl', false, 320.0),
    ('uz_Latn', false, 393.0),
    ('en', false, 393.0),
  ]) {
    final name = 'lang_sheet_$lang${dark ? '_dark' : ''}_${width.round()}';
    testWidgets(name, (tester) async {
      final prefs = await _prefs(lang);
      final List<Override> overrides = [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        sessionProvider.overrideWith(FakeSession.new),
        prefsProvider.overrideWithValue(prefs),
      ];
      await savePreview(
        tester,
        'lang_login_$lang${dark ? '_dark' : ''}_${width.round()}',
        const LoginScreen(),
        overrides: overrides,
        lang: lang,
        dark: dark,
        size: Size(width, 852),
      );
      await tester.tap(find.byType(LanguageSwitch));
      await captureCurrent(tester, name);
    });
  }

  // ── Mavjud ekranlar kirill va yangi lotinda
  for (final (lang, width) in const [('uz_Cyrl', 393.0), ('uz_Latn', 393.0), ('uz_Cyrl', 320.0)]) {
    testWidgets('lang_home_${lang}_${width.round()}', (tester) async {
      final prefs = await _prefs(lang);
      await savePreview(
        tester,
        'lang_home_${lang}_${width.round()}',
        const HomeScreen(),
        overrides: [...basePreviewOverrides(), ...homePreviewOverrides(), prefsProvider.overrideWithValue(prefs)],
        lang: lang,
        size: Size(width, 1500),
      );
    });

    testWidgets('lang_profile_${lang}_${width.round()}', (tester) async {
      final prefs = await _prefs(lang);
      await savePreview(
        tester,
        'lang_profile_${lang}_${width.round()}',
        const ProfileScreen(),
        overrides: [...basePreviewOverrides(), ...profilePreviewOverrides(), prefsProvider.overrideWithValue(prefs)],
        lang: lang,
        size: Size(width, 1700),
      );
    });

    testWidgets('lang_sos_${lang}_${width.round()}', (tester) async {
      await savePreview(
        tester,
        'lang_sos_${lang}_${width.round()}',
        const SosScreen(),
        overrides: sosPreviewOverrides(),
        lang: lang,
        size: Size(width, 1400),
      );
    });
  }
}
