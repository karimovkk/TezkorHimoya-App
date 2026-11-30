import 'package:intl/intl.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';

/// Skan nomlari: standart nom ("Skan 21.11.2026 17:30"), ko'rinadigan nom va
/// ulashiladigan fayl nomi.
abstract final class ScanNames {
  /// Nom uzunligi chegarasi (belgi).
  static const maxLength = 80;

  /// "Skan 21.11.2026 17:30" (ilova yozuvida: "Скан …", "Scan …").
  static String defaultName(AppLocalizations l, DateTime when) =>
      l.scannerDefaultName(DateFormat('dd.MM.yyyy HH:mm').format(when.toLocal()));

  /// Ro'yxatdagi nom: bo'sh bo'lsa (tiklangan skan) — standart nom.
  static String display(AppLocalizations l, SavedScan scan) =>
      scan.name.trim().isEmpty ? defaultName(l, scan.createdAt) : scan.name.trim();

  /// Yozilgan nom: ortiqcha bo'shliqlarsiz, [maxLength] gacha (bo'sh — '').
  static String clean(String name) {
    final s = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    final runes = s.runes.toList();
    return runes.length <= maxLength ? s : String.fromCharCodes(runes.take(maxLength)).trim();
  }

  /// Ulashiladigan fayl nomi: `<nom>.pdf`. Harflar (har qanday yozuv — kirill,
  /// yangi lotin), raqamlar va oddiy belgilar qoladi; `:` → `-` (vaqtdagi),
  /// yo'l va boshqaruv belgilari olib tashlanadi; bosh nuqta yo'q.
  static String fileName(String name, {String fallback = 'Scan'}) => '${_stem(name, fallback)}.pdf';

  /// Rasm sifatida ulashiladigan [n]-sahifa ([total] tadan) nomi: `<nom>.jpg`
  /// (bitta sahifa) yoki `<nom> 2.jpg`.
  static String imageName(String name, int n, int total, {String fallback = 'Scan'}) =>
      total <= 1 ? '${_stem(name, fallback)}.jpg' : '${_stem(name, fallback)} $n.jpg';

  static String _stem(String name, String fallback) {
    var s = clean(name).replaceAll(':', '-');
    s = s.replaceAll(RegExp(r'[\\/*?"<>|\u0000-\u001F\u007F]'), '_');
    s = s.replaceAll(RegExp(r'^[.\s]+'), '').trim();
    return s.isEmpty ? fallback : s;
  }
}
