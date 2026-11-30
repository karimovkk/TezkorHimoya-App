import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

/// Ovozli xabar tili — telefonning nutqni tanish tizimiga beriladigan til.
///
/// [code] — native kanalga ketadigan qisqa kod (`uz` / `ru` / `en`),
/// [tag] — BCP-47 belgisi (Apple `DictationTranscriber` uchun). O'zbek
/// nutqi bitta til: [uz] va [uzCyrl] faqat matn yozuvida farq qiladi
/// (lotin yoki kirill) — buni faqat Tezkor Himoya o'girishi beradi
/// ([serverCode], backend STT 2026-11-23).
enum VoiceLang {
  uz('uz', 'uz-UZ', 'uz'),
  uzCyrl('uz', 'uz-UZ', 'uz_cyrl'),
  ru('ru', 'ru-RU', 'ru'),
  en('en', 'en-US', '');

  const VoiceLang(this.code, this.tag, this.serverCode);

  final String code;
  final String tag;

  /// Tezkor Himoya'ga yuboriladigan `lang` ('' — u o'girmaydi).
  final String serverCode;

  /// Ilova tilidan: kirill interfeysda — kirill matn, qolgan o'zbek yozuvlarida — lotin.
  static VoiceLang fromApp(AppLanguage lang) => switch (lang) {
    AppLanguage.ru => VoiceLang.ru,
    AppLanguage.en => VoiceLang.en,
    AppLanguage.uzCyrl => VoiceLang.uzCyrl,
    AppLanguage.uz || AppLanguage.uzLatn => VoiceLang.uz,
  };

  /// Native javobidagi koddan (`uz`, `ru-RU` …); tanilmasa — null.
  static VoiceLang? tryParse(Object? raw) {
    final code = (raw is String ? raw : '').trim().toLowerCase().split(RegExp('[-_]')).first;
    for (final v in values) {
      if (v.code == code) return v;
    }
    return null;
  }

  /// Tezkor Himoya javobidagi `lang` dan (`uz_latn`, `uz_cyrl`, `ru`); tanilmasa — null.
  static VoiceLang? fromServer(String raw) => switch (raw.trim().toLowerCase()) {
    'uz' || 'uz_latn' => VoiceLang.uz,
    'uz_cyrl' => VoiceLang.uzCyrl,
    'ru' => VoiceLang.ru,
    'en' => VoiceLang.en,
    _ => null,
  };

  /// Tilning nomi interfeys tilida ("Ruscha", "Русский", "Russian").
  String label(AppLocalizations l) => switch (this) {
    VoiceLang.uz => l.voiceTextLangUz,
    VoiceLang.uzCyrl => l.voiceTextLangUzCyrl,
    VoiceLang.ru => l.voiceTextLangRu,
    VoiceLang.en => l.voiceTextLangEn,
  };
}
