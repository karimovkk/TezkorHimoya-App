import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

/// Tayyor hujjat nomlari (advokat oynasidagi hujjat turi kartalari — `DocPresetGrid`).
enum DocPreset { passport, lease, employment, court }

/// Tayyor nomlar backendga doim o'zbekcha (hozirgi lotin) ketadi — mijoz
/// ilovasi, Telegram/SMS xabari va ikkala tomon bir xil nomni ko'radi;
/// ekranda esa ilova tilida ko'rsatiladi: nom 5 tilning birortasidagi tayyor
/// nomga mos kelsa — o'sha nomning joriy tildagisi. Advokat o'zi yozgan nom
/// hech qachon o'zgartirilmaydi (o'girilmaydi ham).
abstract final class DocRequestPresets {
  /// Backendga yuboriladigan nomlar — `parts/doc_requests/uz.arb` bilan bir xil
  /// (test tekshiradi).
  static const canonical = <DocPreset, String>{
    DocPreset.passport: 'Pasport nusxasi',
    DocPreset.lease: 'Ijara shartnomasi',
    DocPreset.employment: 'Mehnat shartnomasi',
    DocPreset.court: 'Sud qarori',
  };

  /// Kartadagi nom (ilova tilida).
  static String label(AppLocalizations l, DocPreset p) => switch (p) {
    DocPreset.passport => l.docRequestsPresetPassport,
    DocPreset.lease => l.docRequestsPresetLease,
    DocPreset.employment => l.docRequestsPresetEmployment,
    DocPreset.court => l.docRequestsPresetCourt,
  };

  /// Nom → tayyor nom (5 tilning birortasida; katta-kichik harf, bo'shliq va
  /// tutuq belgisi farqi hisobga olinmaydi). Mos kelmasa — null.
  static DocPreset? match(String title) {
    final t = _norm(title);
    if (t.isEmpty) return null;
    return _index[t];
  }

  /// Ekrandagi nom: tayyor nom — ilova tilida, qolgani — o'zgarishsiz.
  static String display(AppLocalizations l, String title) {
    final p = match(title);
    return p == null ? title.trim() : label(l, p);
  }

  static final Map<String, DocPreset> _index = () {
    final out = <String, DocPreset>{};
    for (final p in DocPreset.values) {
      out[_norm(canonical[p]!)] = p;
      for (final lang in AppLanguage.values) {
        out[_norm(label(lookupAppLocalizations(lang.locale), p))] = p;
      }
    }
    return out;
  }();

  static final _apostrophes = RegExp("[ʻʼ‘’`´']");
  static final _spaces = RegExp(r'\s+');

  static String _norm(String s) =>
      s.trim().toLowerCase().replaceAll(_apostrophes, "'").replaceAll(_spaces, ' ').replaceAll(RegExp(r'[.]+$'), '');
}
