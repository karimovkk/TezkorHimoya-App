import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';

/// Advokatning hujjat so'rovi ko'rinishi (2026-11-21, v3 "A"): nom, ish
/// kartasining 4 qadami (navbat oqimi — Yangi → Olindi → Tayyor →
/// Yuborildi) va belgilari. Biznes qoidalari — [DocRules] da.
abstract final class DocJobView {
  static const _glyphs = 'assets/images/glyphs';
  static const _statuses = 'assets/images/statuses';

  /// Qadam belgilari: so'rov, olindi (qo'l berish), tayyor hujjat, yuborildi.
  static const glyphs = [
    '$_statuses/request.png',
    '$_glyphs/handshake.png',
    '$_statuses/done.png',
    '$_glyphs/send.png',
  ];

  /// Topshirish qadamlari belgilari: yuklab olish, yuklash, yuborish.
  static const glyphDownload = '$_glyphs/download.png';
  static const glyphUpload = '$_glyphs/upload.png';
  static const glyphSend = '$_glyphs/send.png';

  /// Qadam nomlari (qisqa): Yangi · Olindi · Tayyor · Yuborildi.
  static List<String> labels(AppLocalizations l) => [
    l.sellerWorkV3DocStepNew,
    l.sellerWorkV3DocStepTaken,
    l.sellerWorkV3DocStepReady,
    l.sellerWorkV3DocStepSent,
  ];

  /// Ish kartasidagi bosqich ([DocRules.badge] bo'yicha): 1..4.
  static int step(String badge) => switch (badge) {
    'taken' || 'progress' => 2,
    'ready' => 3,
    'sent' => 4,
    _ => 1,
  };

  /// Hujjat nomi (shablon, xizmat — backend katalogi, ilova yozuvida).
  static String title(BuildContext context, LawyerDocRequest r) {
    final raw = [r.title, r.templateName, r.serviceName].firstWhere((s) => s.isNotEmpty, orElse: () => '');
    return raw.isNotEmpty ? serverText(context, raw) : AppLocalizations.of(context).sellerWorkDocTitle;
  }

  /// Mijoz so'ragan hujjat turi (nomdan farq qilsa; aks holda '').
  static String type(BuildContext context, LawyerDocRequest r, String title) {
    final t = r.requestedDocumentType.trim();
    if (t.isEmpty) return '';
    final text = serverText(context, t);
    return text == title ? '' : text;
  }

  /// Yuborilgan (yakunlangan) yozuv — ro'yxatda ixcham karta.
  static bool closed(LawyerDocRequest r) => r.status == 'completed';
}
