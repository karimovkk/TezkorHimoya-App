import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';

/// Hujjat sarlavhasi: backend bergan sarlavha (o'z tilida, tarjimasiz; o'zbek
/// interfeysida ilova yozuvida — [serverTextIn]). Faqat hujjatlar yuklanmagan
/// paytdagi bo'sh qator uchun ilovaning o'z nomi.
///
/// Backend ba'zi tillarda sarlavhani butunlay bosh harflarda beradi
/// ("ПОЛИТИКА COOKIE"): ro'yxat va havolalarda tinch o'qilsin deb gap
/// ko'rinishiga keltiriladi ("Политика cookie"). So'zlar o'zgarmaydi.
String legalDocTitle(AppLocalizations l, ConsentDoc doc) {
  final title = doc.title.trim();
  if (title.isNotEmpty) return serverTextIn(l, _sentenceCase(title));
  return switch (doc.slug) {
    'terms' || 'user_offer' => l.legalDocOffer,
    'privacy' => l.legalDocPrivacy,
    'legal_disclaimer' || 'disclaimer' || 'platform_rules' => l.legalDocRules,
    'cookie' => l.legalDocCookie,
    'personal_data_consent' => l.legalDocPersonalData,
    'remote_assistance_consent' => l.legalDocRemoteAssistance,
    _ => _humanize(doc.slug),
  };
}

/// Hujjat nomi ostidagi tinch qator: "Versiya 1.0 · 14 sentabr 2026" (sana —
/// ilova yozuvida); tarjimasi e'lon qilinmagan hujjatda — "· O'zbek tilida"
/// ([withFallback]; ko'ruvchida buni sarlavha ostidagi izoh aytadi).
String legalDocMeta(AppLocalizations l, ConsentDoc doc, {bool withFallback = true}) {
  final date = doc.createdAtDate;
  return [
    if (doc.version.isNotEmpty) l.legalVersion(doc.version),
    if (date != null) formatLongDate(date, l.localeName),
    if (withFallback && doc.fallback) l.legalFallbackShort,
  ].join(' · ');
}

/// "Hujjat o'zbek tilida" izohidagi so'ralgan til nomi.
String legalFallbackLanguage(AppLocalizations l, ConsentDoc doc) =>
    doc.requestedLanguage == 'ru' ? l.legalLangRu : l.legalLangEn;

String _humanize(String slug) {
  final s = slug.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// Hamma harfi bosh harf bo'lgan sarlavha → gap ko'rinishi (birinchi harf
/// katta). Kichik harfi bor sarlavha o'zgarmaydi.
String _sentenceCase(String s) {
  final letters = _letter.allMatches(s).map((m) => m.group(0)!).join();
  if (letters.length < 4 || letters != letters.toUpperCase() || letters == letters.toLowerCase()) return s;
  final low = s.toLowerCase();
  final first = _letter.firstMatch(low);
  if (first == null) return low;
  return low.replaceRange(first.start, first.end, first.group(0)!.toUpperCase());
}
