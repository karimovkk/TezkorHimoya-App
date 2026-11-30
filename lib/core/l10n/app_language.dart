import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

/// Ilova tillari (2026-11-18, foydalanuvchi qarori): o'zbekcha — hozirgi
/// lotin (standart, "eski"), yangi lotin alifbosi ("yangi", O'RQ-1184) va
/// kirill; ruscha va inglizcha.
///
/// [code] — `Prefs` da saqlanadigan qiymat. Backendga til doim
/// [backendCode] (`uz` / `ru` / `en`) sifatida ketadi: o'zbek yozuvi faqat
/// interfeysniki (`langCodeProvider`, `Localizations.localeOf(context).languageCode`).
enum AppLanguage {
  uz('uz'),
  uzLatn('uz_Latn'),
  uzCyrl('uz_Cyrl'),
  ru('ru'),
  en('en');

  const AppLanguage(this.code);

  /// Saqlanadigan kod: `uz`, `uz_Latn`, `uz_Cyrl`, `ru`, `en`.
  final String code;

  /// Yangi alifbodagi harflar (til tanlagichidagi izoh uchun).
  static const newLetters = 'Ö, Ğ, Ş, Ç';

  /// Flutter lokali (yozuv `scriptCode` bilan).
  Locale get locale => switch (this) {
    AppLanguage.uzLatn => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
    AppLanguage.uzCyrl => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    AppLanguage.uz => const Locale('uz'),
    AppLanguage.ru => const Locale('ru'),
    AppLanguage.en => const Locale('en'),
  };

  /// Backendga yuboriladigan til: hamma o'zbek yozuvida `uz`.
  String get backendCode => locale.languageCode;

  /// Advokat AI yordamchilari tili (MD 2026-11-26 §4–5): `uz`, `uz_latn`, `uz_cyrl`, `ru`, `en`.
  String get aiLocale => switch (this) {
    AppLanguage.uzLatn => 'uz_latn',
    AppLanguage.uzCyrl => 'uz_cyrl',
    AppLanguage.uz => 'uz',
    AppLanguage.ru => 'ru',
    AppLanguage.en => 'en',
  };

  /// O'zbekcha variantmi.
  bool get isUzbek => backendCode == 'uz';

  /// Saqlangan qiymatdan: eski versiyalar (`uz`, `ru`, `en`), boshqa
  /// ko'rinishlar (`uz-Cyrl`, `uz_cyrl`, `ru_RU`) ham tushuniladi; noma'lum
  /// yoki bo'sh — standart [AppLanguage.uz].
  static AppLanguage fromCode(String? code) => tryParse(code) ?? AppLanguage.uz;

  /// [fromCode] ning qat'iy varianti: tanilmasa `null`.
  static AppLanguage? tryParse(String? code) {
    final parts = (code ?? '').trim().toLowerCase().split(RegExp('[-_]'));
    return switch (parts) {
      ['uz', 'cyrl', ...] => AppLanguage.uzCyrl,
      ['uz', 'latn', ...] => AppLanguage.uzLatn,
      ['uz', ...] => AppLanguage.uz,
      ['ru', ...] => AppLanguage.ru,
      ['en', ...] => AppLanguage.en,
      _ => null,
    };
  }

  /// Flutter lokalidan.
  static AppLanguage fromLocale(Locale locale) => switch ((locale.languageCode, locale.scriptCode)) {
    ('uz', 'Cyrl') => AppLanguage.uzCyrl,
    ('uz', 'Latn') => AppLanguage.uzLatn,
    ('ru', _) => AppLanguage.ru,
    ('en', _) => AppLanguage.en,
    _ => AppLanguage.uz,
  };

  /// Tilning o'z nomi, o'z yozuvida (interfeys tilidan qat'i nazar).
  String nativeName(AppLocalizations l) => switch (this) {
    AppLanguage.uz => l.langNameUz,
    AppLanguage.uzLatn => l.langNameUzLatn,
    AppLanguage.uzCyrl => l.langNameUzCyrl,
    AppLanguage.ru => l.langNameRu,
    AppLanguage.en => l.langNameEn,
  };

  /// Yorliq: hozirgi lotin — "eski", yangi alifbo — "yangi".
  String? badge(AppLocalizations l) => switch (this) {
    AppLanguage.uz => l.langBadgeOld,
    AppLanguage.uzLatn => l.langBadgeNew,
    _ => null,
  };

  /// O'zbek yozuvlari uchun qisqa izoh (interfeys tilida).
  String? hint(AppLocalizations l) => switch (this) {
    AppLanguage.uz => l.langHintUz,
    AppLanguage.uzLatn => l.langHintUzLatn(newLetters),
    AppLanguage.uzCyrl => l.langHintUzCyrl,
    _ => null,
  };
}
