import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_language.dart';
import 'network/api_client.dart';
import 'storage/prefs.dart';
import 'storage/secure_storage.dart';

export 'l10n/app_language.dart' show AppLanguage;

/// Tokenlar ombori.
final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

/// Oddiy sozlamalar. `main()` da `Prefs.load()` bilan override qilinadi.
final prefsProvider = Provider<Prefs>(
  (ref) => throw UnimplementedError('prefsProvider main() da override qilinishi kerak'),
);

/// Yagona HTTP mijoz. Hamma `*_api.dart` fayllari shuni ishlatadi.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(tokens: ref.watch(secureStoreProvider));
  ref.onDispose(client.dispose);
  return client;
});

/// Ilova tili (interfeys lokali): `uz` — hozirgi lotin (standart), `uz_Latn` —
/// yangi lotin alifbosi, `uz_Cyrl` — kirill (`Locale.fromSubtags` bilan),
/// `ru`, `en`. Tillar ro'yxati — [AppLanguage].
final localeProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends Notifier<Locale> {
  /// Saqlanadigan kodlar ([AppLanguage.code]).
  static const supported = ['uz', 'uz_Latn', 'uz_Cyrl', 'ru', 'en'];

  @override
  Locale build() => AppLanguage.fromCode(ref.read(prefsProvider).locale).locale;

  /// [code] — [supported] dan biri (`uz-Cyrl` kabi ko'rinishlari ham
  /// tushuniladi); noma'lum kod e'tiborsiz qoldiriladi.
  Future<void> set(String code) async {
    final lang = AppLanguage.tryParse(code);
    if (lang == null) return;
    state = lang.locale;
    await ref.read(prefsProvider).setLocale(lang.code);
  }
}

/// Joriy ilova tili ([localeProvider] dan).
final appLanguageProvider = Provider<AppLanguage>((ref) => AppLanguage.fromLocale(ref.watch(localeProvider)));

/// Backend `lang` parametri uchun joriy til kodi: `uz` / `ru` / `en`. O'zbek
/// yozuvi (kirill, yangi lotin) faqat interfeysniki — backendga doim `uz`.
final langCodeProvider = Provider<String>((ref) => ref.watch(localeProvider).languageCode);

/// Tema rejimi: tizim / yorug' / qorong'i.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    switch (ref.read(prefsProvider).themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(prefsProvider).setThemeMode(mode.name);
  }
}
