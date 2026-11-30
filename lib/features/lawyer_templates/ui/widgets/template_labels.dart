import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

/// Shablon yo'nalishi va tili yozuvlari.
abstract final class TemplateLabels {
  /// Yo'nalish: ma'lum kalit — tarjimasi; aks holda backend nomi (ilova
  /// yozuvida), u ham bo'lmasa — kalitdan o'qiladigan matn.
  static String category(AppLocalizations l, String key, {String fallback = ''}) => switch (key) {
    'legal-doc-civil' => l.lawyerTemplatesCatCivil,
    'legal-doc-economic' => l.lawyerTemplatesCatEconomic,
    'legal-doc-administrative' => l.lawyerTemplatesCatAdministrative,
    'legal-doc-criminal' => l.lawyerTemplatesCatCriminal,
    _ => fallback.trim().isNotEmpty ? serverTextIn(l, fallback.trim()) : _humanize(key),
  };

  /// Til ('' — noma'lum kod ko'rsatilmaydi).
  static String language(AppLocalizations l, String code) => switch (code.trim().toLowerCase()) {
    'uz-cyrl' || 'uz_cyrl' => l.lawyerTemplatesLangUzCyrl,
    'uz-latn' || 'uz_latn' || 'uz' => l.lawyerTemplatesLangUzLatn,
    'ru' => l.lawyerTemplatesLangRu,
    'en' => l.lawyerTemplatesLangEn,
    _ => '',
  };

  /// `legal-doc-family` → "Legal doc family" (xom kod ko'rinmasin).
  static String _humanize(String key) {
    final s = key.replaceAll(RegExp(r'[-_]+'), ' ').trim();
    return s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}';
  }
}
